import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../database/db_helper.dart';
import '../models/finance_models.dart';
import '../services/auth_service.dart';
import '../services/self_host_server.dart';
import '../services/sync_client.dart';

class SettingsPage extends StatefulWidget {
  final List<Wallet> wallets;
  final String Function(double) money;
  final Future<void> Function() onReload;
  final VoidCallback onServerChanged;
  final VoidCallback onLockNow;

  const SettingsPage({
    super.key,
    required this.wallets,
    required this.money,
    required this.onReload,
    required this.onServerChanged,
    required this.onLockNow,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  static const _githubOwner = 'zuperdinzzz';
  static const _githubRepoUrl = "https:" "//github.com/zuperdinzzz/dompetme";

  final _hostCtrl = TextEditingController(text: '192.168.6.100:8088');
  final _syncTokenCtrl = TextEditingController();
  final _tokenCtrl = TextEditingController();
  final _portCtrl = TextEditingController(text: '8088');
  final _uuid = const Uuid();

  UserAccount? _account;
  bool _bioAvailable = false;
  bool _bioEnabled = false;
  String? _pin;

  @override
  void initState() {
    super.initState();
    _loadAuthState();
  }

  Future<void> _loadAuthState() async {
    final acc = await AuthService.instance.getSavedAccount();
    final avail = await AuthService.instance.isBiometricAvailable();
    final bio = await AuthService.instance.isBiometricEnabled();
    final pin = await AuthService.instance.getPin();
    final myToken = await DbHelper.instance.getOrCreateSelfHostToken();
    final savedHost = await DbHelper.instance.getSetting('remote_sync_host');
    final savedSyncTok = await DbHelper.instance.getSetting('remote_sync_token');
    if (!mounted) return;
    setState(() {
      _account = acc;
      _bioAvailable = avail;
      _bioEnabled = bio;
      _pin = pin;
      _tokenCtrl.text = myToken;
      if (savedHost != null && savedHost.isNotEmpty) _hostCtrl.text = savedHost;
      if (savedSyncTok != null && savedSyncTok.isNotEmpty) _syncTokenCtrl.text = savedSyncTok;
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text('Akun Aplikasi', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                IconButton(tooltip: 'Atur Google Client ID', icon: const Icon(Icons.key, size: 20), onPressed: _configGoogleOAuth),
              ]),
              if (_account != null) ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundImage: _account!.photoUrl != null ? NetworkImage(_account!.photoUrl!) : null,
                    child: _account!.photoUrl == null ? Text(_account!.name[0].toUpperCase()) : null,
                  ),
                  title: Text(_account!.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${_account!.email} • ${_account!.provider == 'google' ? 'Akun Google' : 'Akun Lokal'}'),
                  trailing: TextButton(
                    onPressed: () async {
                      await AuthService.instance.logout();
                      await _loadAuthState();
                      await widget.onReload();
                    },
                    child: const Text('Keluar'),
                  ),
                ),
              ] else ...[
                const Text('Hubungkan akun Google atau buat profil lokal agar identitas Anda tampil di aplikasi.'),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _loginGoogle,
                      icon: const Icon(Icons.g_mobiledata, size: 24),
                      label: const Text('Masuk Google'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _createLocalAccount,
                      icon: const Icon(Icons.person_add_alt),
                      label: const Text('Akun Lokal'),
                    ),
                  ),
                ]),
              ],
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Keamanan & Kunci Aplikasi', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.fingerprint),
                title: const Text('Kunci Sidik Jari (Biometrik)'),
                subtitle: Text(_bioAvailable ? 'Gunakan sidik jari saat membuka aplikasi' : 'Sensor biometrik tidak tersedia di perangkat ini'),
                value: _bioEnabled,
                onChanged: !_bioAvailable
                    ? null
                    : (val) async {
                        if (val) {
                          final ok = await AuthService.instance.authenticateBiometric();
                          if (!ok) return;
                        }
                        await AuthService.instance.setBiometricEnabled(val);
                        await _loadAuthState();
                      },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.pin_outlined),
                title: Text(_pin == null ? 'Atur PIN Keamanan (4-6 digit)' : 'PIN Aktif (${_pin!.length} digit)'),
                subtitle: const Text('Sebagai cadangan atau kunci di Desktop'),
                trailing: TextButton(onPressed: _setPinDialog, child: Text(_pin == null ? 'Atur' : 'Ubah')),
              ),
              if (_bioEnabled || (_pin != null && _pin!.isNotEmpty))
                Align(
                  alignment: Alignment.centerRight,
                  child: OutlinedButton.icon(onPressed: widget.onLockNow, icon: const Icon(Icons.lock_outline, size: 18), label: const Text('Kunci Sekarang')),
                ),
            ]),
          ),
        ),
        const SizedBox(height: 14),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Dompet Saya', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          FilledButton.tonalIcon(onPressed: _addWallet, icon: const Icon(Icons.add, size: 18), label: const Text('Tambah')),
        ]),
        const SizedBox(height: 6),
        ...widget.wallets.map((w) => Card(
              child: ListTile(
                leading: CircleAvatar(radius: 14, backgroundColor: Color(w.colorValue)),
                title: Text(w.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(w.type),
                trailing: Text(widget.money(w.currentBalance), style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            )),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(Platform.isAndroid ? 'Self-Host Server (Android)' : 'Self-Host Server Lokal',
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: TextField(controller: _portCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Port'))),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _tokenCtrl,
                    decoration: InputDecoration(
                      labelText: 'Token Unik Perangkat',
                      suffixIcon: IconButton(
                        tooltip: 'Acak Token Baru',
                        icon: const Icon(Icons.refresh, size: 18),
                        onPressed: () async {
                          final fresh = DbHelper.instance.generateRandomToken();
                          _tokenCtrl.text = fresh;
                          await DbHelper.instance.setSetting('self_host_token', fresh);
                          if (SelfHostServer.instance.isRunning) {
                            await SelfHostServer.instance.stop();
                            await SelfHostServer.instance.start(port: int.tryParse(_portCtrl.text.trim()) ?? 8088, token: fresh);
                            widget.onServerChanged();
                          }
                          if (mounted) setState(() {});
                        },
                      ),
                    ),
                    onChanged: (v) {
                      if (v.trim().isNotEmpty) DbHelper.instance.setSetting('self_host_token', v.trim());
                    },
                  ),
                ),
              ]),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(SelfHostServer.instance.isRunning ? 'Server Aktif (:${SelfHostServer.instance.port})' : 'Server Nonaktif'),
                value: SelfHostServer.instance.isRunning,
                onChanged: (val) async {
                  if (val) {
                    final tok = _tokenCtrl.text.trim().isEmpty ? await DbHelper.instance.getOrCreateSelfHostToken() : _tokenCtrl.text.trim();
                    _tokenCtrl.text = tok;
                    await DbHelper.instance.setSetting('self_host_token', tok);
                    await SelfHostServer.instance.start(port: int.tryParse(_portCtrl.text.trim()) ?? 8088, token: tok);
                  } else {
                    await SelfHostServer.instance.stop();
                  }
                  widget.onServerChanged();
                  setState(() {});
                },
              ),
              if (SelfHostServer.instance.isRunning)
                FutureBuilder<List<String>>(
                  future: SelfHostServer.instance.getLocalIps(),
                  builder: (_, snap) => Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(color: Colors.teal.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(10)),
                    child: SelectableText(
                      'Alamat Host:\n${(snap.data ?? []).map((ip) => 'http://$ip:${SelfHostServer.instance.port}').join('\n')}\nToken: ${SelfHostServer.instance.token}',
                      style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
                    ),
                  ),
                ),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Sinkronisasi ke Host Android', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              TextField(controller: _hostCtrl, decoration: const InputDecoration(labelText: 'IP:Port Host Android', hintText: '192.168.6.15:8088')),
              const SizedBox(height: 8),
              TextField(controller: _syncTokenCtrl, decoration: const InputDecoration(labelText: 'Token dari HP Android', hintText: 'dm-xxxxxxxxxx')),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    try {
                      final host = _hostCtrl.text.trim();
                      final tok = _syncTokenCtrl.text.trim();
                      await DbHelper.instance.setSetting('remote_sync_host', host);
                      await DbHelper.instance.setSetting('remote_sync_token', tok);
                      final msg = await SyncClient.syncWithAndroidHost(hostAddress: host, token: tok);
                      await widget.onReload();
                      messenger.showSnackBar(SnackBar(content: Text(msg)));
                    } catch (e) {
                      messenger.showSnackBar(SnackBar(content: Text('Error: $e')));
                    }
                  },
                  icon: const Icon(Icons.sync),
                  label: const Text('Sync 2-Arah Sekarang'),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: OutlinedButton.icon(onPressed: _exportJson, icon: const Icon(Icons.download), label: const Text('Backup JSON'))),
          const SizedBox(width: 10),
          Expanded(child: OutlinedButton.icon(onPressed: _restoreJson, icon: const Icon(Icons.restore), label: const Text('Restore JSON'))),
        ]),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.asset('assets/icon.png', width: 44, height: 44)),
                const SizedBox(width: 12),
                const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('DompetMe v1.2.1', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                  Text('GitHub: @$_githubOwner'),
                ]),
              ]),
              const SizedBox(height: 12),
              const SelectableText('$_githubRepoUrl\nSQLite Self-Hosted • Android, Linux & Windows', style: TextStyle(fontFamily: 'monospace', fontSize: 12)),
              const SizedBox(height: 10),
              FilledButton.tonalIcon(
                onPressed: () async {
                  final messenger = ScaffoldMessenger.of(context);
                  await Clipboard.setData(const ClipboardData(text: _githubRepoUrl));
                  messenger.showSnackBar(const SnackBar(content: Text('Link GitHub disalin!')));
                },
                icon: const Icon(Icons.copy, size: 18),
                label: const Text('Salin Link GitHub'),
              ),
            ]),
          ),
        ),
      ],
    );
  }

  Future<void> _loginGoogle() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final user = await AuthService.instance.signInWithGoogle();
      await _loadAuthState();
      await widget.onReload();
      messenger.showSnackBar(SnackBar(content: Text('Masuk sebagai ${user.name}')));
    } catch (e) {
      if (e.toString().contains('Client ID')) {
        if (mounted) _configGoogleOAuth();
      } else {
        messenger.showSnackBar(SnackBar(content: Text('Login Google: $e')));
      }
    }
  }

  Future<void> _configGoogleOAuth() async {
    final webCtrl = TextEditingController(text: await DbHelper.instance.getSetting('google_web_client_id') ?? '');
    final deskCtrl = TextEditingController(text: await DbHelper.instance.getSetting('google_desktop_client_id') ?? '');
    final secCtrl = TextEditingController(text: await DbHelper.instance.getSetting('google_desktop_client_secret') ?? '');
    if (!mounted) return;
    await showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Konfigurasi Google OAuth'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Opsional untuk override Client ID bawaan:', style: TextStyle(fontSize: 12)),
        const SizedBox(height: 10),
        TextField(controller: webCtrl, decoration: const InputDecoration(labelText: 'Web Client ID (Android)')),
        const SizedBox(height: 8),
        TextField(controller: deskCtrl, decoration: const InputDecoration(labelText: 'Desktop Client ID (Linux/Windows)')),
        const SizedBox(height: 8),
        TextField(controller: secCtrl, decoration: const InputDecoration(labelText: 'Desktop Client Secret')),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
        FilledButton(
          onPressed: () async {
            await DbHelper.instance.setSetting('google_web_client_id', webCtrl.text.trim());
            await DbHelper.instance.setSetting('google_desktop_client_id', deskCtrl.text.trim());
            await DbHelper.instance.setSetting('google_desktop_client_secret', secCtrl.text.trim());
            if (ctx.mounted) Navigator.pop(ctx);
          },
          child: const Text('Simpan'),
        ),
      ],
    ));
  }

  Future<void> _createLocalAccount() async {
    final nCtrl = TextEditingController(), eCtrl = TextEditingController();
    await showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Buat Akun Lokal'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: nCtrl, decoration: const InputDecoration(labelText: 'Nama Anda')),
        const SizedBox(height: 8),
        TextField(controller: eCtrl, decoration: const InputDecoration(labelText: 'Email')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
        FilledButton(onPressed: () async {
          if (nCtrl.text.trim().isEmpty || eCtrl.text.trim().isEmpty) return;
          await AuthService.instance.saveLocalAccount(nCtrl.text.trim(), eCtrl.text.trim());
          if (ctx.mounted) Navigator.pop(ctx);
          await _loadAuthState();
          await widget.onReload();
        }, child: const Text('Simpan')),
      ],
    ));
  }

  Future<void> _setPinDialog() async {
    final ctrl = TextEditingController(text: _pin ?? '');
    await showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Atur PIN (4-6 Digit)'),
      content: TextField(controller: ctrl, keyboardType: TextInputType.number, maxLength: 6, obscureText: true, decoration: const InputDecoration(labelText: 'Kosongkan untuk hapus PIN')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
        FilledButton(onPressed: () async {
          final v = ctrl.text.trim();
          if (v.isNotEmpty && v.length < 4) return;
          await AuthService.instance.setPin(v);
          if (ctx.mounted) Navigator.pop(ctx);
          await _loadAuthState();
        }, child: const Text('Simpan')),
      ],
    ));
  }

  Future<void> _addWallet() async {
    final nCtrl = TextEditingController(), bCtrl = TextEditingController(text: '0');
    String type = 'Bank';
    await showDialog(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setD) => AlertDialog(
      title: const Text('Tambah Dompet'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: nCtrl, decoration: const InputDecoration(labelText: 'Nama Dompet')),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(initialValue: type, items: ['Tunai', 'Bank', 'E-Wallet', 'Kartu'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(), onChanged: (v) => setD(() => type = v!), decoration: const InputDecoration(labelText: 'Jenis')),
        const SizedBox(height: 8),
        TextField(controller: bCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Saldo Awal')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
        FilledButton(onPressed: () async { if (nCtrl.text.trim().isEmpty) return; await DbHelper.instance.upsertWallet(Wallet(id: _uuid.v4(), name: nCtrl.text.trim(), type: type, initialBalance: double.tryParse(bCtrl.text) ?? 0, colorValue: 0xFF0EA5E9, updatedAt: DateTime.now().toUtc().toIso8601String())); if (ctx.mounted) Navigator.pop(ctx); widget.onReload(); }, child: const Text('Simpan')),
      ],
    )));
  }

  Future<void> _exportJson() async {
    final messenger = ScaffoldMessenger.of(context);
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'dompetme_backup_${DateTime.now().millisecondsSinceEpoch}.json'));
    await file.writeAsString(jsonEncode(await DbHelper.instance.exportAllForSync()));
    messenger.showSnackBar(SnackBar(content: Text('Backup disimpan: ${file.path}')));
  }

  Future<void> _restoreJson() async {
    final messenger = ScaffoldMessenger.of(context);
    final dir = await getApplicationDocumentsDirectory();
    final files = dir.listSync().whereType<File>().where((f) => f.path.endsWith('.json')).toList();
    if (!mounted) return;
    await showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Restore JSON'),
      content: files.isEmpty
          ? Text('Belum ada file .json di ${dir.path}')
          : SizedBox(width: 340, child: ListView.builder(shrinkWrap: true, itemCount: files.length, itemBuilder: (_, i) => ListTile(
              leading: const Icon(Icons.insert_drive_file),
              title: Text(p.basename(files[i].path), style: const TextStyle(fontSize: 13)),
              onTap: () async {
                final nav = Navigator.of(ctx);
                await DbHelper.instance.mergeSyncData(jsonDecode(await files[i].readAsString()) as Map<String, dynamic>);
                nav.pop();
                await widget.onReload();
                messenger.showSnackBar(const SnackBar(content: Text('Restore berhasil!')));
              },
            ))),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Tutup'))],
    ));
  }
}
