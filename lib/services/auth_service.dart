import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:http/http.dart' as http;
import 'package:local_auth/local_auth.dart';
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:url_launcher/url_launcher.dart';
import '../database/db_helper.dart';

const _envWebClientId = String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
const _envDesktopClientId = String.fromEnvironment('GOOGLE_DESKTOP_CLIENT_ID');
const _envDesktopClientSecret = String.fromEnvironment('GOOGLE_DESKTOP_CLIENT_SECRET');

class UserAccount {
  final String name;
  final String email;
  final String? photoUrl;
  final String provider; // 'google' | 'local'

  UserAccount({required this.name, required this.email, this.photoUrl, required this.provider});
}

class AuthService {
  AuthService._();
  static final AuthService instance = AuthService._();

  final LocalAuthentication _localAuth = LocalAuthentication();
  bool isPromptOpen = false;
  bool _googleInited = false;
  String? _initedServerClientId;

  // --- KEAMANAN: FINGERPRINT & PIN ---
  Future<bool> isBiometricAvailable() async {
    if (Platform.isLinux) return false;
    try {
      final supported = await _localAuth.isDeviceSupported();
      final canCheck = await _localAuth.canCheckBiometrics;
      return supported || canCheck;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticateBiometric() async {
    if (Platform.isLinux) return false;
    try {
      isPromptOpen = true;
      return await _localAuth.authenticate(
        localizedReason: 'Buka kunci DompetMe dengan sidik jari',
        persistAcrossBackgrounding: true,
      );
    } on LocalAuthException {
      return false;
    } catch (_) {
      return false;
    } finally {
      isPromptOpen = false;
    }
  }

  Future<bool> isLockEnabled() async {
    final bio = await DbHelper.instance.getSetting('biometric_enabled');
    final pin = await DbHelper.instance.getSetting('pin_code');
    return bio == '1' || (pin != null && pin.isNotEmpty);
  }

  Future<bool> isBiometricEnabled() async => (await DbHelper.instance.getSetting('biometric_enabled')) == '1';
  Future<String?> getPin() => DbHelper.instance.getSetting('pin_code');

  Future<void> setBiometricEnabled(bool val) => DbHelper.instance.setSetting('biometric_enabled', val ? '1' : '0');
  Future<void> setPin(String? pin) => (pin == null || pin.isEmpty)
      ? DbHelper.instance.deleteSetting('pin_code')
      : DbHelper.instance.setSetting('pin_code', pin);

  // --- AKUN PENGGUNA (GOOGLE / LOKAL) ---
  Future<UserAccount?> getSavedAccount() async {
    final email = await DbHelper.instance.getSetting('account_email');
    if (email == null || email.isEmpty) return null;
    return UserAccount(
      name: await DbHelper.instance.getSetting('account_name') ?? 'Pengguna',
      email: email,
      photoUrl: await DbHelper.instance.getSetting('account_photo'),
      provider: await DbHelper.instance.getSetting('account_provider') ?? 'local',
    );
  }

  Future<void> saveLocalAccount(String name, String email) async {
    await DbHelper.instance.setSetting('account_name', name);
    await DbHelper.instance.setSetting('account_email', email);
    await DbHelper.instance.setSetting('account_provider', 'local');
    await DbHelper.instance.deleteSetting('account_photo');
  }

  Future<void> logout() async {
    if (Platform.isAndroid || Platform.isIOS || Platform.isMacOS) {
      try {
        if (_googleInited) await GoogleSignIn.instance.signOut();
      } catch (_) {}
    }
    await DbHelper.instance.deleteSetting('account_name');
    await DbHelper.instance.deleteSetting('account_email');
    await DbHelper.instance.deleteSetting('account_photo');
    await DbHelper.instance.deleteSetting('account_provider');
  }

  Future<UserAccount> signInWithGoogle() async {
    if (Platform.isAndroid || Platform.isIOS || Platform.isMacOS) {
      final savedWeb = await DbHelper.instance.getSetting('google_web_client_id');
      final webClientId = (savedWeb != null && savedWeb.trim().isNotEmpty) ? savedWeb : _envWebClientId;
      if (webClientId == null || webClientId.trim().isEmpty) {
        throw Exception('Atur Google Web Client ID terlebih dahulu di pengaturan akun.');
      }
      if (!_googleInited || _initedServerClientId != webClientId) {
        await GoogleSignIn.instance.initialize(serverClientId: webClientId.trim());
        _googleInited = true;
        _initedServerClientId = webClientId;
      }
      final account = await GoogleSignIn.instance.authenticate();
      final user = UserAccount(
        name: account.displayName ?? account.email.split('@').first,
        email: account.email,
        photoUrl: account.photoUrl,
        provider: 'google',
      );
      await _persistGoogleUser(user);
      return user;
    } else {
      return _signInGoogleDesktopOAuth();
    }
  }

  Future<UserAccount> _signInGoogleDesktopOAuth() async {
    final savedDesk = await DbHelper.instance.getSetting('google_desktop_client_id');
    final savedSec = await DbHelper.instance.getSetting('google_desktop_client_secret');
    final clientId = (savedDesk != null && savedDesk.trim().isNotEmpty) ? savedDesk : _envDesktopClientId;
    final clientSecret = (savedSec != null && savedSec.trim().isNotEmpty) ? savedSec : _envDesktopClientSecret;
    if (clientId == null || clientId.trim().isEmpty) {
      throw Exception('Atur Google Desktop Client ID terlebih dahulu di pengaturan akun.');
    }

    final verifier = _randomVerifier();
    final challenge = base64UrlEncode(sha256.convert(utf8.encode(verifier)).bytes).replaceAll('=', '');

    String? authCode;
    HttpServer? server;
    final done = <String>[];

    server = await shelf_io.serve((Request req) {
      authCode = req.url.queryParameters['code'];
      final err = req.url.queryParameters['error'];
      if (err != null) done.add(err);
      return Response.ok(
        '<html><body style="font-family:sans-serif;text-align:center;margin-top:60px"><h2>Login Berhasil!</h2><p>Silakan kembali ke aplikasi DompetMe.</p></body></html>',
        headers: {'content-type': 'text/html; charset=utf-8'},
      );
    }, InternetAddress.loopbackIPv4, 0);

    final redirectUri = 'http://127.0.0.1:${server.port}';
    final authUri = Uri.https('accounts.google.com', '/o/oauth2/v2/auth', {
      'client_id': clientId.trim(),
      'redirect_uri': redirectUri,
      'response_type': 'code',
      'scope': 'openid email profile',
      'code_challenge': challenge,
      'code_challenge_method': 'S256',
    });

    await launchUrl(authUri, mode: LaunchMode.externalApplication);

    final deadline = DateTime.now().add(const Duration(minutes: 2));
    while (authCode == null && done.isEmpty && DateTime.now().isBefore(deadline)) {
      await Future.delayed(const Duration(milliseconds: 250));
    }
    await server.close(force: true);

    if (authCode == null) throw Exception('Login Google dibatalkan atau timeout.');

    final tokenRes = await http.post(
      Uri.parse('https://oauth2.googleapis.com/token'),
      body: {
        'client_id': clientId.trim(),
        if (clientSecret.trim().isNotEmpty) 'client_secret': clientSecret.trim(),
        'code': authCode!,
        'code_verifier': verifier,
        'grant_type': 'authorization_code',
        'redirect_uri': redirectUri,
      },
    );
    final tokenJson = jsonDecode(tokenRes.body) as Map<String, dynamic>;
    final accessToken = tokenJson['access_token'] as String?;
    if (accessToken == null) throw Exception('Gagal mendapatkan token Google: ${tokenRes.body}');

    final profileRes = await http.get(
      Uri.parse('https://www.googleapis.com/oauth2/v3/userinfo'),
      headers: {'Authorization': 'Bearer $accessToken'},
    );
    final pJson = jsonDecode(profileRes.body) as Map<String, dynamic>;
    final user = UserAccount(
      name: (pJson['name'] ?? 'Pengguna Google').toString(),
      email: (pJson['email'] ?? '').toString(),
      photoUrl: pJson['picture']?.toString(),
      provider: 'google',
    );
    await _persistGoogleUser(user);
    return user;
  }

  Future<void> _persistGoogleUser(UserAccount u) async {
    await DbHelper.instance.setSetting('account_name', u.name);
    await DbHelper.instance.setSetting('account_email', u.email);
    await DbHelper.instance.setSetting('account_provider', 'google');
    if (u.photoUrl != null) await DbHelper.instance.setSetting('account_photo', u.photoUrl!);
  }

  String _randomVerifier() {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-._~';
    final rnd = Random.secure();
    return List.generate(64, (_) => chars[rnd.nextInt(chars.length)]).join();
  }
}
