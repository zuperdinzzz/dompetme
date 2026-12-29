import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';
import '../database/db_helper.dart';
import '../models/finance_models.dart';
import '../services/auth_service.dart';
import '../services/self_host_server.dart';
import '../services/sync_client.dart';
import '../services/update_service.dart';
import '../utils/app_strings.dart';

class SettingsPage extends StatefulWidget {
  final String lang;
  final ValueChanged<String> onChangeLang;
  final List<Wallet> wallets;
  final String Function(double) money;
  final Future<void> Function() onReload;
  final VoidCallback onServerChanged;
  final VoidCallback onLockNow;

  const SettingsPage({
    super.key,
    required this.lang,
    required this.onChangeLang,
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
  static const _websiteUrl = "https:" "//zuperdinzzz-blue.vercel.app/html/";

  final _hostCtrl = TextEditingController(text: '192.168.6.100:8088');
  final _syncTokenCtrl = TextEditingController();
  final _tokenCtrl = TextEditingController();
  final _portCtrl = TextEditingController(text: '8088');
  final _uuid = const Uuid();

  UserAccount? _account;
  bool _bioAvailable = false, _bioEnabled = false;
  String? _pin;

  String t(String k) => L10n.t(widget.lang, k);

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
      _account = acc; _bioAvailable = avail; _bioEnabled = bio; _pin = pin;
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
        // PILIHAN BAHASA
        Card(
          child: ListTile(
            leading: const Icon(Icons.language),
            title: Text(t('language'), style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(L10n.nameOf(widget.lang)),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => L10n.showPicker(context, widget.lang, widget.onChangeLang),
          ),
        ),
        const SizedBox(height: 8),

        // AKUN GOOGLE / LOKAL
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(t('app_account'), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
                IconButton(icon: const Icon(Icons.key, size: 20), onPressed: _configGoogleOAuth),
              ]),
              if (_account != null) ...[
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundImage: _account!.photoUrl != null ? NetworkImage(_account!.photoUrl!) : null,
                    child: _account!.photoUrl == null ? Text(_account!.name[0].toUpperCase()) : null,
                  ),
                  title: Text(_account!.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('${_account!.email} • ${_account!.provider}'),
                  trailing: TextButton(onPressed: () async { await AuthService.instance.logout(); await _loadAuthState(); await widget.onReload(); }, child: Text(t('logout'))),
                ),
              ] else ...[
                Text(t('account_desc'), style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: FilledButton.icon(onPressed: _loginGoogle, icon: const Icon(Icons.g_mobiledata, size: 24), label: Text(t('login_google')))),
                  const SizedBox(width: 8),
                  Expanded(child: OutlinedButton.icon(onPressed: _createLocalAccount, icon: const Icon(Icons.person_add_alt), label: Text(t('local_account')))),
                ]),
              ],
            ]),
          ),
        ),
        const SizedBox(height: 12),

        // KEAMANAN
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('security_lock'), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(Icons.fingerprint),
                title: Text(t('bio_lock')),
                subtitle: Text(_bioAvailable ? t('bio_sub') : t('bio_unavail')),
                value: _bioEnabled,
                onChanged: !_bioAvailable ? null : (val) async {
                  if (val && !await AuthService.instance.authenticateBiometric()) return;
                  await AuthService.instance.setBiometricEnabled(val);
                  await _loadAuthState();
                },
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.pin_outlined),
                title: Text(_pin == null ? t('pin_set') : '${t('pin_active')} (${_pin!.length})'),
                subtitle: Text(t('pin_sub')),
                trailing: TextButton(onPressed: _setPinDialog, child: Text(_pin == null ? t('set') : t('change'))),
              ),
              if (_bioEnabled || (_pin != null && _pin!.isNotEmpty))
                Align(alignment: Alignment.centerRight, child: OutlinedButton.icon(onPressed: widget.onLockNow, icon: const Icon(Icons.lock_outline, size: 18), label: Text(t('lock_now')))),
            ]),
          ),
        ),
        const SizedBox(height: 14),

        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(t('my_wallets'), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          FilledButton.tonalIcon(onPressed: () => _walletDialog(), icon: const Icon(Icons.add, size: 18), label: Text(t('add'))),
        ]),
        const SizedBox(height: 6),
        ...widget.wallets.map((w) {
          final col = Color(w.colorValue);
          return Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: col.withValues(alpha: 0.45), width: 1.2)),
            child: ListTile(
              leading: CircleAvatar(radius: 16, backgroundColor: col.withValues(alpha: 0.16), child: Icon(Icons.wallet_rounded, color: col, size: 18)),
              title: Text(L10n.translateWallet(widget.lang, w.name), style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text(L10n.translateWalletType(widget.lang, w.type), style: TextStyle(color: col, fontSize: 12)),
              trailing: Text(widget.money(w.currentBalance), style: L10n.numStyle(size: 13, color: col)),
              onTap: () => _walletDialog(existing: w),
            ),
          );
        }),
        const SizedBox(height: 12),

        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(Platform.isAndroid ? t('self_host_android') : t('self_host_local'), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: TextField(controller: _portCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: t('port')))),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: TextField(
                    controller: _tokenCtrl,
                    decoration: InputDecoration(
                      labelText: t('device_token'),
                      suffixIcon: IconButton(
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
                    onChanged: (v) { if (v.trim().isNotEmpty) DbHelper.instance.setSetting('self_host_token', v.trim()); },
                  ),
                ),
              ]),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(SelfHostServer.instance.isRunning ? '${t('server_on')} (:${SelfHostServer.instance.port})' : t('server_off')),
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
                      '${(snap.data ?? []).map((ip) => 'http://$ip:${SelfHostServer.instance.port}').join('\n')}\nToken: ${SelfHostServer.instance.token}',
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
              Text(t('sync_to_android'), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              TextField(controller: _hostCtrl, decoration: InputDecoration(labelText: t('host_ip_port'), hintText: '192.168.6.15:8088')),
              const SizedBox(height: 8),
              TextField(controller: _syncTokenCtrl, decoration: InputDecoration(labelText: t('android_token'), hintText: 'dm-xxxxxxxxxx')),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    try {
                      final host = _hostCtrl.text.trim(), tok = _syncTokenCtrl.text.trim();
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
                  label: Text(t('sync_now')),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: OutlinedButton.icon(onPressed: _exportJson, icon: const Icon(Icons.download), label: Text(t('backup_json')))),
          const SizedBox(width: 10),
          Expanded(child: OutlinedButton.icon(onPressed: _restoreJson, icon: const Icon(Icons.restore), label: Text(t('restore_json')))),
        ]),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                ClipRRect(borderRadius: BorderRadius.circular(10), child: Image.asset('assets/icon.png', width: 46, height: 46)),
                const SizedBox(width: 12),
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text('${t('about_app')} • DompetMe v${UpdateService.currentVersion}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  const Text('Developer: @$_githubOwner • Local-First SQLite', style: TextStyle(fontSize: 12)),
                ])),
              ]),
              const Divider(height: 22),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(child: Icon(Icons.code, size: 20)),
                title: Text(t('open_github'), style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text(_githubRepoUrl, style: TextStyle(fontSize: 12)),
                trailing: IconButton(
                  tooltip: t('copy_github'),
                  icon: const Icon(Icons.copy, size: 18),
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    await Clipboard.setData(const ClipboardData(text: _githubRepoUrl));
                    messenger.showSnackBar(SnackBar(content: Text(t('github_copied'))));
                  },
                ),
                onTap: () => _openUrl(_githubRepoUrl),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(child: Icon(Icons.public, size: 20)),
                title: Text(t('open_website'), style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: const Text(_websiteUrl, style: TextStyle(fontSize: 12)),
                trailing: IconButton(
                  icon: const Icon(Icons.copy, size: 18),
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    await Clipboard.setData(const ClipboardData(text: _websiteUrl));
                    messenger.showSnackBar(SnackBar(content: Text(t('github_copied'))));
                  },
                ),
                onTap: () => _openUrl(_websiteUrl),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonalIcon(
                  onPressed: _manualCheckUpdate,
                  icon: const Icon(Icons.update, size: 18),
                  label: Text(t('check_update')),
                ),
              ),
            ]),
          ),
        ),
      ],
    );
  }

    Future<void> _manualCheckUpdate() async {
    final messenger = ScaffoldMessenger.of(context);
    final info = await UpdateService.checkForUpdate();
    if (!mounted) return;
    if (info != null) {
      await UpdateService.showUpdateDialog(context, widget.lang, info);
    } else {
      messenger.showSnackBar(
        SnackBar(content: Text('${t('up_to_date')} (v${UpdateService.currentVersion})')),
      );
    }
  }

  Future<void> _openUrl(String url) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    if (!ok) messenger.showSnackBar(SnackBar(content: Text('Error: $url')));
  }

  Future<void> _loginGoogle() async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final user = await AuthService.instance.signInWithGoogle();
      await _loadAuthState();
      await widget.onReload();
      messenger.showSnackBar(SnackBar(content: Text(user.name)));
    } catch (e) {
      if (e.toString().contains('Client ID')) { if (mounted) _configGoogleOAuth(); }
      else { messenger.showSnackBar(SnackBar(content: Text('$e'))); }
    }
  }

  Future<void> _configGoogleOAuth() async {
    final webCtrl = TextEditingController(text: await DbHelper.instance.getSetting('google_web_client_id') ?? '');
    final deskCtrl = TextEditingController(text: await DbHelper.instance.getSetting('google_desktop_client_id') ?? '');
    final secCtrl = TextEditingController(text: await DbHelper.instance.getSetting('google_desktop_client_secret') ?? '');
    if (!mounted) return;
    await showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Google OAuth'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: webCtrl, decoration: const InputDecoration(labelText: 'Web Client ID (Android)')),
        const SizedBox(height: 8),
        TextField(controller: deskCtrl, decoration: const InputDecoration(labelText: 'Desktop Client ID')),
        const SizedBox(height: 8),
        TextField(controller: secCtrl, decoration: const InputDecoration(labelText: 'Desktop Client Secret')),
      ])),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('cancel'))),
        FilledButton(onPressed: () async {
          await DbHelper.instance.setSetting('google_web_client_id', webCtrl.text.trim());
          await DbHelper.instance.setSetting('google_desktop_client_id', deskCtrl.text.trim());
          await DbHelper.instance.setSetting('google_desktop_client_secret', secCtrl.text.trim());
          if (ctx.mounted) Navigator.pop(ctx);
        }, child: Text(t('save'))),
      ],
    ));
  }

  Future<void> _createLocalAccount() async {
    final nCtrl = TextEditingController(), eCtrl = TextEditingController();
    await showDialog(context: context, builder: (ctx) => AlertDialog(
      title: Text(t('local_account')),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: nCtrl, decoration: InputDecoration(labelText: t('note'))),
        const SizedBox(height: 8),
        TextField(controller: eCtrl, decoration: const InputDecoration(labelText: 'Email')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('cancel'))),
        FilledButton(onPressed: () async {
          if (nCtrl.text.trim().isEmpty || eCtrl.text.trim().isEmpty) return;
          await AuthService.instance.saveLocalAccount(nCtrl.text.trim(), eCtrl.text.trim());
          if (ctx.mounted) Navigator.pop(ctx);
          await _loadAuthState();
          await widget.onReload();
        }, child: Text(t('save'))),
      ],
    ));
  }

  Future<void> _setPinDialog() async {
    final ctrl = TextEditingController(text: _pin ?? '');
    await showDialog(context: context, builder: (ctx) => AlertDialog(
      title: Text(t('pin_set')),
      content: TextField(controller: ctrl, keyboardType: TextInputType.number, maxLength: 6, obscureText: true),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('cancel'))),
        FilledButton(onPressed: () async {
          final v = ctrl.text.trim();
          if (v.isNotEmpty && v.length < 4) return;
          await AuthService.instance.setPin(v);
          if (ctx.mounted) Navigator.pop(ctx);
          await _loadAuthState();
        }, child: Text(t('save'))),
      ],
    ));
  }

  Future<void> _walletDialog({Wallet? existing}) async {
    final nCtrl = TextEditingController(text: existing?.name ?? '');
    final bCtrl = TextEditingController(text: (existing?.initialBalance ?? 0).toStringAsFixed(0));
    String type = existing?.type ?? 'Bank';
    int colorVal = existing?.colorValue ?? L10n.walletPalette.first;
    final cur = L10n.currencySymbol(widget.lang).trim();

    await showDialog(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setD) => AlertDialog(
      title: Text(existing == null ? t('add') : t('edit_wallet')),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        TextField(controller: nCtrl, decoration: InputDecoration(labelText: t('wallet'))),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: ['Tunai', 'Bank', 'E-Wallet', 'Kartu'].contains(type) ? type : 'Bank',
          items: ['Tunai', 'Bank', 'E-Wallet', 'Kartu'].map((e) => DropdownMenuItem(value: e, child: Text(L10n.translateWalletType(widget.lang, e)))).toList(),
          onChanged: (v) => setD(() => type = v!),
        ),
        const SizedBox(height: 8),
        TextField(controller: bCtrl, keyboardType: TextInputType.number, style: L10n.numStyle(), decoration: InputDecoration(labelText: '${t('amount')} ($cur)')),
        const SizedBox(height: 14),
        Text(t('wallet_color'), style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: L10n.walletPalette.map((cv) {
          final sel = cv == colorVal;
          return GestureDetector(
            onTap: () => setD(() => colorVal = cv),
            child: Container(
              width: 30, height: 30,
              decoration: BoxDecoration(
                color: Color(cv), shape: BoxShape.circle,
                border: sel ? Border.all(color: Theme.of(ctx).colorScheme.onSurface, width: 2.5) : null,
              ),
              child: sel ? const Icon(Icons.check, color: Colors.white, size: 16) : null,
            ),
          );
        }).toList()),
      ])),
      actions: [
        if (existing != null && widget.wallets.length > 1)
          TextButton(onPressed: () async { await DbHelper.instance.softDelete('wallets', existing.id); if (ctx.mounted) Navigator.pop(ctx); widget.onReload(); }, child: Text(t('delete'), style: const TextStyle(color: Colors.red))),
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('cancel'))),
        FilledButton(onPressed: () async {
          if (nCtrl.text.trim().isEmpty) return;
          await DbHelper.instance.upsertWallet(Wallet(
            id: existing?.id ?? _uuid.v4(), name: nCtrl.text.trim(), type: type,
            initialBalance: double.tryParse(bCtrl.text) ?? 0, colorValue: colorVal,
            updatedAt: DateTime.now().toUtc().toIso8601String(),
          ));
          if (ctx.mounted) Navigator.pop(ctx);
          widget.onReload();
        }, child: Text(t('save'))),
      ],
    )));
  }

  Future<void> _exportJson() async {
    final messenger = ScaffoldMessenger.of(context);
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'dompetme_backup_${DateTime.now().millisecondsSinceEpoch}.json'));
    await file.writeAsString(jsonEncode(await DbHelper.instance.exportAllForSync()));
    messenger.showSnackBar(SnackBar(content: Text(file.path)));
  }

  Future<void> _restoreJson() async {
    final messenger = ScaffoldMessenger.of(context);
    final dir = await getApplicationDocumentsDirectory();
    final files = dir.listSync().whereType<File>().where((f) => f.path.endsWith('.json')).toList();
    if (!mounted) return;
    await showDialog(context: context, builder: (ctx) => AlertDialog(
      title: Text(t('restore_json')),
      content: files.isEmpty
          ? Text(dir.path)
          : SizedBox(width: 340, child: ListView.builder(shrinkWrap: true, itemCount: files.length, itemBuilder: (_, i) => ListTile(
              leading: const Icon(Icons.insert_drive_file),
              title: Text(p.basename(files[i].path), style: const TextStyle(fontSize: 13)),
              onTap: () async {
                final nav = Navigator.of(ctx);
                await DbHelper.instance.mergeSyncData(jsonDecode(await files[i].readAsString()) as Map<String, dynamic>);
                nav.pop();
                await widget.onReload();
                messenger.showSnackBar(const SnackBar(content: Text('OK')));
              },
            ))),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('close')))],
    ));
  }
}
