import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import '../database/db_helper.dart';
import '../models/finance_models.dart';
import '../services/self_host_server.dart';
import '../services/sync_client.dart';

class SettingsPage extends StatefulWidget {
  final List<Wallet> wallets;
  final String Function(double) money;
  final Future<void> Function() onReload;
  final VoidCallback onServerChanged;

  const SettingsPage({
    super.key,
    required this.wallets,
    required this.money,
    required this.onReload,
    required this.onServerChanged,
  });

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  static const _githubOwner = 'zuperdinzzz';
  static const _githubRepoUrl =
      'https://github.com/zuperdinzzz/dompetme'\;

  final _hostCtrl = TextEditingController(text: '192.168.6.100:8088');
  final _tokenCtrl = TextEditingController(text: 'dompetme123');
  final _portCtrl = TextEditingController(text: '8088');
  final _uuid = const Uuid();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Kelola Dompet',
                style: Theme.of(context).textTheme.titleMedium),
            TextButton.icon(
              onPressed: _addWallet,
              icon: const Icon(Icons.add),
              label: const Text('Tambah'),
            ),
          ],
        ),
        ...widget.wallets.map((w) => Card(
              child: ListTile(
                leading: CircleAvatar(backgroundColor: Color(w.colorValue)),
                title: Text(w.name),
                subtitle: Text(w.type),
                trailing: Text(widget.money(w.currentBalance),
                    style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            )),
        const Divider(height: 28),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  Platform.isAndroid
                      ? 'Self-Host Database Server (Android)'
                      : 'Self-Host Server Lokal',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 6),
                const Text(
                  'Nyalakan agar Desktop Linux/Windows di Wi-Fi atau Tailscale yang sama bisa sinkronisasi 2-arah ke database perangkat ini.',
                ),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(
                    child: TextField(
                      controller: _portCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                          labelText: 'Port',
                          border: OutlineInputBorder(),
                          isDense: true),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: TextField(
                      controller: _tokenCtrl,
                      decoration: const InputDecoration(
                          labelText: 'Token',
                          border: OutlineInputBorder(),
                          isDense: true),
                    ),
                  ),
                ]),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(SelfHostServer.instance.isRunning
                      ? 'Server AKTIF (Port ${SelfHostServer.instance.port})'
                      : 'Server NONAKTIF'),
                  value: SelfHostServer.instance.isRunning,
                  onChanged: (val) async {
                    if (val) {
                      final pNum = int.tryParse(_portCtrl.text.trim()) ?? 8088;
                      await SelfHostServer.instance
                          .start(port: pNum, token: _tokenCtrl.text.trim());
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
                    builder: (_, snap) {
                      final ips = snap.data ?? [];
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.green.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'Alamat Host:\n${ips.map((ip) => 'http://$ip:${SelfHostServer.instance.port}').join('\n')}\nToken: ${SelfHostServer.instance.token}',
                          style: const TextStyle(fontFamily: 'monospace'),
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Sinkronisasi ke Host Android',
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                TextField(
                  controller: _hostCtrl,
                  decoration: const InputDecoration(
                    labelText: 'IP:Port Host Android',
                    hintText: '192.168.6.15:8088',
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 10),
                FilledButton.icon(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    try {
                      final msg = await SyncClient.syncWithAndroidHost(
                        hostAddress: _hostCtrl.text.trim(),
                        token: _tokenCtrl.text.trim(),
                      );
                      await widget.onReload();
                      messenger.showSnackBar(SnackBar(content: Text(msg)));
                    } catch (e) {
                      messenger
                          .showSnackBar(SnackBar(content: Text('Error: $e')));
                    }
                  },
                  icon: const Icon(Icons.sync),
                  label: const Text('Sync 2-Arah Sekarang'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _exportJson,
              icon: const Icon(Icons.download),
              label: const Text('Backup JSON'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: OutlinedButton.icon(
              onPressed: _restoreJson,
              icon: const Icon(Icons.restore),
              label: const Text('Restore JSON'),
            ),
          ),
        ]),
        const Divider(height: 32),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  CircleAvatar(
                    backgroundColor:
                        Theme.of(context).colorScheme.primaryContainer,
                    child: const Icon(Icons.code),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('DompetMe Self-Host v1.1',
                            style: Theme.of(context)
                                .textTheme
                                .titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold)),
                        const Text('Developer / Owner: @$_githubOwner'),
                      ],
                    ),
                  ),
                ]),
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color:
                        Theme.of(context).colorScheme.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const SelectableText(
                    'Repository GitHub:\n$_githubRepoUrl\n\nDatabase: dompetme.db (SQLite Self-Hosted)\nPlatform: Android, Linux & Windows\nInspirasi: github.com/ilramdhan/dompetku',
                    style: TextStyle(fontFamily: 'monospace', fontSize: 12),
                  ),
                ),
                const SizedBox(height: 10),
                FilledButton.tonalIcon(
                  onPressed: () async {
                    final messenger = ScaffoldMessenger.of(context);
                    await Clipboard.setData(
                        const ClipboardData(text: _githubRepoUrl));
                    messenger.showSnackBar(
                      const SnackBar(
                          content: Text('Link GitHub disalin: $_githubRepoUrl')),
                    );
                  },
                  icon: const Icon(Icons.copy),
                  label: const Text('Salin Link GitHub Saya'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 80),
      ],
    );
  }

  Future<void> _addWallet() async {
    final nCtrl = TextEditingController();
    final bCtrl = TextEditingController(text: '0');
    String type = 'Bank';
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: const Text('Tambah Dompet'),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(
                controller: nCtrl,
                decoration: const InputDecoration(labelText: 'Nama Dompet')),
            DropdownButtonFormField<String>(
              initialValue: type,
              items: ['Tunai', 'Bank', 'E-Wallet', 'Kartu']
                  .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                  .toList(),
              onChanged: (v) => setD(() => type = v!),
              decoration: const InputDecoration(labelText: 'Jenis'),
            ),
            TextField(
              controller: bCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Saldo Awal'),
            ),
          ]),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Batal')),
            FilledButton(
              onPressed: () async {
                if (nCtrl.text.trim().isEmpty) return;
                await DbHelper.instance.upsertWallet(Wallet(
                  id: _uuid.v4(),
                  name: nCtrl.text.trim(),
                  type: type,
                  initialBalance: double.tryParse(bCtrl.text) ?? 0,
                  colorValue: 0xFF0EA5E9,
                  updatedAt: DateTime.now().toUtc().toIso8601String(),
                ));
                if (ctx.mounted) Navigator.pop(ctx);
                widget.onReload();
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _exportJson() async {
    final messenger = ScaffoldMessenger.of(context);
    final dir = await getApplicationDocumentsDirectory();
    final ts = DateTime.now().millisecondsSinceEpoch;
    final file = File(p.join(dir.path, 'dompetme_backup_$ts.json'));
    await file
        .writeAsString(jsonEncode(await DbHelper.instance.exportAllForSync()));
    messenger
        .showSnackBar(SnackBar(content: Text('Backup disimpan: ${file.path}')));
  }

  Future<void> _restoreJson() async {
    final messenger = ScaffoldMessenger.of(context);
    final dir = await getApplicationDocumentsDirectory();
    final files = dir
        .listSync()
        .whereType<File>()
        .where((f) => f.path.endsWith('.json'))
        .toList();
    if (!mounted) return;
    await showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore dari Backup JSON'),
        content: files.isEmpty
            ? Text('Belum ada file .json di ${dir.path}')
            : SizedBox(
                width: 340,
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: files.length,
                  itemBuilder: (_, i) => ListTile(
                    leading: const Icon(Icons.insert_drive_file),
                    title: Text(p.basename(files[i].path),
                        style: const TextStyle(fontSize: 13)),
                    onTap: () async {
                      final nav = Navigator.of(ctx);
                      final raw = await files[i].readAsString();
                      await DbHelper.instance.mergeSyncData(
                          jsonDecode(raw) as Map<String, dynamic>);
                      nav.pop();
                      await widget.onReload();
                      messenger.showSnackBar(
                          const SnackBar(content: Text('Restore berhasil!')));
                    },
                  ),
                ),
              ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text('Tutup'))
        ],
      ),
    );
  }
}
