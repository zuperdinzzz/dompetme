import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import 'database/db_helper.dart';
import 'models/finance_models.dart';
import 'services/self_host_server.dart';
import 'services/sync_client.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DbHelper.instance.database;
  runApp(const DompetMeApp());
}

class DompetMeApp extends StatelessWidget {
  const DompetMeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DompetMe Self-Host',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0F766E),
          brightness: Brightness.light,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF14B8A6),
          brightness: Brightness.dark,
        ),
      ),
      themeMode: ThemeMode.system,
      home: const HomeShell(),
    );
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;
  List<Wallet> _wallets = [];
  List<CategoryItem> _categories = [];
  List<TransactionItem> _transactions = [];
  bool _loading = true;
  String _searchQuery = '';
  String _filterType = 'all';

  final _fmt = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  final _uuid = const Uuid();

  @override
  void initState() {
    super.initState();
    _reloadData();
  }

  Future<void> _reloadData() async {
    final w = await DbHelper.instance.getWallets();
    final c = await DbHelper.instance.getCategories();
    final t = await DbHelper.instance.getTransactions();
    if (!mounted) return;
    setState(() {
      _wallets = w;
      _categories = c;
      _transactions = t;
      _loading = false;
    });
  }

  double get _totalBalance => _wallets.fold(0.0, (sum, w) => sum + w.currentBalance);

  double _monthlyTotal(String type) {
    final now = DateTime.now();
    return _transactions.where((t) {
      final dt = DateTime.parse(t.date).toLocal();
      return t.type == type && dt.year == now.year && dt.month == now.month;
    }).fold(0.0, (sum, t) => sum + t.amount);
  }

  String _walletName(String? id) => _wallets.where((w) => w.id == id).firstOrNull?.name ?? '-';
  String _categoryName(String? id) => _categories.where((c) => c.id == id).firstOrNull?.name ?? 'Tanpa Kategori';

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 800;
    final pages = [
      _buildDashboard(),
      _buildTransactionsPage(),
      _buildReportBudgetPage(),
      _buildWalletsAndSelfHostPage(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('DompetMe', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          if (SelfHostServer.instance.isRunning)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Chip(
                avatar: const Icon(Icons.dns, size: 16, color: Colors.green),
                label: Text('Host :${SelfHostServer.instance.port}'),
              ),
            ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Row(
              children: [
                if (isDesktop)
                  NavigationRail(
                    selectedIndex: _tabIndex,
                    onDestinationSelected: (i) => setState(() => _tabIndex = i),
                    labelType: NavigationRailLabelType.all,
                    destinations: const [
                      NavigationRailDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: Text('Beranda')),
                      NavigationRailDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: Text('Transaksi')),
                      NavigationRailDestination(icon: Icon(Icons.pie_chart_outline), selectedIcon: Icon(Icons.pie_chart), label: Text('Laporan')),
                      NavigationRailDestination(icon: Icon(Icons.account_balance_wallet_outlined), selectedIcon: Icon(Icons.account_balance_wallet), label: Text('Dompet & Host')),
                    ],
                  ),
                Expanded(child: pages[_tabIndex]),
              ],
            ),
      bottomNavigationBar: isDesktop
          ? null
          : NavigationBar(
              selectedIndex: _tabIndex,
              onDestinationSelected: (i) => setState(() => _tabIndex = i),
              destinations: const [
                NavigationDestination(icon: Icon(Icons.dashboard), label: 'Beranda'),
                NavigationDestination(icon: Icon(Icons.receipt_long), label: 'Transaksi'),
                NavigationDestination(icon: Icon(Icons.pie_chart), label: 'Laporan'),
                NavigationDestination(icon: Icon(Icons.dns), label: 'Dompet & Host'),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddTransactionSheet,
        icon: const Icon(Icons.add),
        label: const Text('Catat'),
      ),
    );
  }

  Widget _buildDashboard() {
    final incomeMonth = _monthlyTotal('income');
    final expenseMonth = _monthlyTotal('expense');

    return RefreshIndicator(
      onRefresh: _reloadData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Total Kekayaan Bersih'),
                  const SizedBox(height: 6),
                  Text(_fmt.format(_totalBalance), style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: _summaryPill('Pemasukan (Bln Ini)', incomeMonth, Colors.green)),
                      const SizedBox(width: 12),
                      Expanded(child: _summaryPill('Pengeluaran (Bln Ini)', expenseMonth, Colors.red)),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Text('Dompet Saya', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          SizedBox(
            height: 105,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _wallets.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, i) {
                final w = _wallets[i];
                return SizedBox(
                  width: 185,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(radius: 6, backgroundColor: Color(w.colorValue)),
                              const SizedBox(width: 8),
                              Expanded(child: Text(w.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600))),
                            ],
                          ),
                          Text(_fmt.format(w.currentBalance), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                          Text(w.type, style: Theme.of(context).textTheme.bodySmall),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 20),
          Text('Transaksi Terbaru', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (_transactions.isEmpty)
            const Card(child: Padding(padding: EdgeInsets.all(24), child: Center(child: Text('Belum ada transaksi. Klik tombol + Catat.'))))
          else
            ..._transactions.take(10).map(_txTile),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _summaryPill(String title, double val, Color color) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 11)),
          const SizedBox(height: 4),
          Text(_fmt.format(val), style: TextStyle(fontWeight: FontWeight.bold, color: color)),
        ],
      ),
    );
  }

  Widget _txTile(TransactionItem t) {
    final isInc = t.type == 'income';
    final isTrf = t.type == 'transfer';
    final color = isInc ? Colors.green : (isTrf ? Colors.blue : Colors.red);
    final prefix = isInc ? '+' : (isTrf ? '⇄ ' : '-');
    final title = isTrf ? 'Transfer: ${_walletName(t.walletId)} → ${_walletName(t.toWalletId)}' : _categoryName(t.categoryId);
    final dateStr = DateFormat('dd MMM yyyy, HH:mm').format(DateTime.parse(t.date).toLocal());

    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: color.withValues(alpha: 0.15),
          child: Icon(isInc ? Icons.arrow_downward : (isTrf ? Icons.swap_horiz : Icons.arrow_upward), color: color),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('${t.note.isNotEmpty ? '${t.note} • ' : ''}${_walletName(t.walletId)} • $dateStr', maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: Text('$prefix${_fmt.format(t.amount)}', style: TextStyle(fontWeight: FontWeight.bold, color: color)),
        onLongPress: () async {
          final ok = await showDialog<bool>(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Hapus transaksi?'),
              actions: [
                TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
                FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Hapus')),
              ],
            ),
          );
          if (ok == true) {
            await DbHelper.instance.softDeleteTransaction(t.id);
            _reloadData();
          }
        },
      ),
    );
  }

  Widget _buildTransactionsPage() {
    final filtered = _transactions.where((t) {
      if (_filterType != 'all' && t.type != _filterType) return false;
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        if (!t.note.toLowerCase().contains(q) && !_categoryName(t.categoryId).toLowerCase().contains(q)) return false;
      }
      return true;
    }).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            children: [
              TextField(
                decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Cari catatan atau kategori...', border: OutlineInputBorder(), isDense: true),
                onChanged: (v) => setState(() => _searchQuery = v),
              ),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    for (final entry in const {'all': 'Semua', 'expense': 'Pengeluaran', 'income': 'Pemasukan', 'transfer': 'Transfer'}.entries)
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(entry.value),
                          selected: _filterType == entry.key,
                          onSelected: (_) => setState(() => _filterType = entry.key),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 80),
            itemCount: filtered.length,
            itemBuilder: (_, i) => _txTile(filtered[i]),
          ),
        ),
      ],
    );
  }

  Widget _buildReportBudgetPage() {
    final now = DateTime.now();
    final expenseCats = _categories.where((c) => c.type == 'expense').toList();

    double spentForCat(String catId) => _transactions.where((t) {
          final dt = DateTime.parse(t.date).toLocal();
          return t.type == 'expense' && t.categoryId == catId && dt.year == now.year && dt.month == now.month;
        }).fold(0.0, (s, t) => s + t.amount);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Anggaran Bulan Ini', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        ...expenseCats.map((c) {
          final spent = spentForCat(c.id);
          final limit = c.budgetLimit;
          final ratio = limit > 0 ? (spent / limit).clamp(0.0, 1.0) : 0.0;
          final statusColor = limit <= 0 ? Colors.grey : (spent > limit ? Colors.red : (ratio >= 0.8 ? Colors.orange : Colors.green));
          final statusText = limit <= 0 ? 'Tanpa Batas' : (spent > limit ? 'Lewat Batas!' : (ratio >= 0.8 ? 'Hampir Habis' : 'Aman'));

          return Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(c.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text(statusText, style: TextStyle(color: statusColor, fontWeight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  if (limit > 0) LinearProgressIndicator(value: ratio, color: statusColor, minHeight: 8, borderRadius: BorderRadius.circular(4)),
                  const SizedBox(height: 6),
                  Text(limit > 0 ? '${_fmt.format(spent)} / ${_fmt.format(limit)}' : 'Terpakai: ${_fmt.format(spent)}', style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 80),
      ],
    );
  }

  Widget _buildWalletsAndSelfHostPage() {
    final hostController = TextEditingController(text: '192.168.1.10:8088');
    final tokenController = TextEditingController(text: 'dompetme123');

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Kelola Dompet', style: Theme.of(context).textTheme.titleMedium),
            TextButton.icon(onPressed: _showAddWalletDialog, icon: const Icon(Icons.add), label: const Text('Tambah Dompet')),
          ],
        ),
        ..._wallets.map((w) => Card(
              child: ListTile(
                leading: CircleAvatar(backgroundColor: Color(w.colorValue)),
                title: Text(w.name),
                subtitle: Text(w.type),
                trailing: Text(_fmt.format(w.currentBalance), style: const TextStyle(fontWeight: FontWeight.bold)),
              ),
            )),
        const Divider(height: 32),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(Platform.isAndroid ? 'Self-Host Database Server (Android)' : 'Self-Host Server Lokal', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 6),
                const Text('Nyalakan agar perangkat lain (Desktop Linux/Windows) di Wi-Fi / Tailscale yang sama bisa sinkronisasi 2-arah ke database perangkat ini.'),
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(SelfHostServer.instance.isRunning ? 'Server AKTIF (Port ${SelfHostServer.instance.port})' : 'Server NONAKTIF'),
                  value: SelfHostServer.instance.isRunning,
                  onChanged: (val) async {
                    if (val) {
                      await SelfHostServer.instance.start(port: 8088, token: 'dompetme123');
                    } else {
                      await SelfHostServer.instance.stop();
                    }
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
                        decoration: BoxDecoration(color: Colors.green.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                        child: Text('Alamat Host:\n${ips.map((ip) => 'http://$ip:${SelfHostServer.instance.port}').join('\n')}\nToken: ${SelfHostServer.instance.token}', style: const TextStyle(fontFamily: 'monospace')),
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
                Text('Sinkronisasi ke Host Android', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 10),
                TextField(controller: hostController, decoration: const InputDecoration(labelText: 'IP:Port Host Android', hintText: '192.168.1.15:8088', border: OutlineInputBorder(), isDense: true)),
                const SizedBox(height: 10),
                TextField(controller: tokenController, decoration: const InputDecoration(labelText: 'Token Keamanan', border: OutlineInputBorder(), isDense: true)),
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () async {
                    try {
                      final msg = await SyncClient.syncWithAndroidHost(hostAddress: hostController.text.trim(), token: tokenController.text.trim());
                      await _reloadData();
                      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                    } catch (e) {
                      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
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
        OutlinedButton.icon(
          onPressed: () async {
            final data = await DbHelper.instance.exportAllForSync();
            final dir = await getApplicationDocumentsDirectory();
            final file = File(p.join(dir.path, 'dompetme_backup_${DateTime.now().millisecondsSinceEpoch}.json'));
            await file.writeAsString(jsonEncode(data));
            if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Backup disimpan di: ${file.path}')));
          },
          icon: const Icon(Icons.download),
          label: const Text('Ekspor Backup JSON Lokal'),
        ),
        const SizedBox(height: 80),
      ],
    );
  }

  Future<void> _showAddWalletDialog() async {
    final nameCtrl = TextEditingController();
    final balCtrl = TextEditingController(text: '0');
    String type = 'Bank';

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlg) => AlertDialog(
          title: const Text('Tambah Dompet'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: const InputDecoration(labelText: 'Nama Dompet')),
              DropdownButtonFormField<String>(
                initialValue: type,
                items: ['Tunai', 'Bank', 'E-Wallet', 'Kartu'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                onChanged: (v) => setDlg(() => type = v!),
                decoration: const InputDecoration(labelText: 'Jenis'),
              ),
              TextField(controller: balCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Saldo Awal')),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            FilledButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                await DbHelper.instance.upsertWallet(Wallet(
                  id: _uuid.v4(),
                  name: nameCtrl.text.trim(),
                  type: type,
                  initialBalance: double.tryParse(balCtrl.text) ?? 0,
                  colorValue: 0xFF0EA5E9,
                  updatedAt: DateTime.now().toUtc().toIso8601String(),
                ));
                if (ctx.mounted) Navigator.pop(ctx);
                _reloadData();
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddTransactionSheet() async {
    if (_wallets.isEmpty) return;
    String txType = 'expense';
    String walletId = _wallets.first.id;
    String? toWalletId = _wallets.length > 1 ? _wallets[1].id : _wallets.first.id;
    String? categoryId = _categories.where((c) => c.type == 'expense').firstOrNull?.id;

    final amountCtrl = TextEditingController();
    final adminCtrl = TextEditingController(text: '0');
    final noteCtrl = TextEditingController();

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final cats = _categories.where((c) => c.type == txType).toList();
          if (txType != 'transfer' && (categoryId == null || !cats.any((c) => c.id == categoryId))) {
            categoryId = cats.firstOrNull?.id;
          }

          return Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'expense', label: Text('Keluar')),
                      ButtonSegment(value: 'income', label: Text('Masuk')),
                      ButtonSegment(value: 'transfer', label: Text('Transfer')),
                    ],
                    selected: {txType},
                    onSelectionChanged: (s) => setSheet(() => txType = s.first),
                  ),
                  const SizedBox(height: 12),
                  TextField(controller: amountCtrl, keyboardType: TextInputType.number, autofocus: true, decoration: const InputDecoration(labelText: 'Nominal (Rp)', border: OutlineInputBorder())),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    initialValue: walletId,
                    decoration: InputDecoration(labelText: txType == 'transfer' ? 'Dari Dompet' : 'Dompet', border: const OutlineInputBorder()),
                    items: _wallets.map((w) => DropdownMenuItem(value: w.id, child: Text(w.name))).toList(),
                    onChanged: (v) => setSheet(() => walletId = v!),
                  ),
                  const SizedBox(height: 10),
                  if (txType == 'transfer') ...[
                    DropdownButtonFormField<String>(
                      initialValue: toWalletId,
                      decoration: const InputDecoration(labelText: 'Ke Dompet', border: OutlineInputBorder()),
                      items: _wallets.map((w) => DropdownMenuItem(value: w.id, child: Text(w.name))).toList(),
                      onChanged: (v) => setSheet(() => toWalletId = v),
                    ),
                    const SizedBox(height: 10),
                    TextField(controller: adminCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Biaya Admin (Opsional)', border: OutlineInputBorder())),
                  ] else
                    DropdownButtonFormField<String>(
                      initialValue: categoryId,
                      decoration: const InputDecoration(labelText: 'Kategori', border: OutlineInputBorder()),
                      items: cats.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(),
                      onChanged: (v) => setSheet(() => categoryId = v),
                    ),
                  const SizedBox(height: 10),
                  TextField(controller: noteCtrl, decoration: const InputDecoration(labelText: 'Catatan', border: OutlineInputBorder())),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () async {
                        final amount = double.tryParse(amountCtrl.text) ?? 0;
                        if (amount <= 0) return;
                        final now = DateTime.now().toUtc().toIso8601String();
                        await DbHelper.instance.upsertTransaction(
                          TransactionItem(
                            id: _uuid.v4(),
                            walletId: walletId,
                            toWalletId: txType == 'transfer' ? toWalletId : null,
                            categoryId: txType == 'transfer' ? null : categoryId,
                            type: txType,
                            amount: amount,
                            adminFee: txType == 'transfer' ? (double.tryParse(adminCtrl.text) ?? 0) : 0,
                            note: noteCtrl.text.trim(),
                            date: now,
                            updatedAt: now,
                          ),
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        _reloadData();
                      },
                      child: const Text('Simpan Transaksi'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
