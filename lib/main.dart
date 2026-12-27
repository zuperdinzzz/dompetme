import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import 'database/db_helper.dart';
import 'models/finance_models.dart';
import 'pages/assets_page.dart';
import 'pages/settings_page.dart';
import 'services/self_host_server.dart';
import 'utils/quick_parser.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DbHelper.instance.database;
  await DbHelper.instance.processDueRecurringRules();
  runApp(const DompetMeApp());
}

class DompetMeApp extends StatefulWidget {
  const DompetMeApp({super.key});
  @override
  State<DompetMeApp> createState() => _DompetMeAppState();
}

class _DompetMeAppState extends State<DompetMeApp> {
  ThemeMode _themeMode = ThemeMode.system;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DompetMe Self-Host',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0F766E), brightness: Brightness.light)),
      darkTheme: ThemeData(useMaterial3: true, colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF14B8A6), brightness: Brightness.dark)),
      themeMode: _themeMode,
      home: HomeShell(
        themeMode: _themeMode,
        onToggleTheme: () => setState(() => _themeMode = _themeMode == ThemeMode.dark ? ThemeMode.light : ThemeMode.dark),
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  final ThemeMode themeMode;
  final VoidCallback onToggleTheme;
  const HomeShell({super.key, required this.themeMode, required this.onToggleTheme});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tabIndex = 0;
  bool _privacyMode = false;
  bool _loading = true;

  List<Wallet> _wallets = [];
  List<Pocket> _pockets = [];
  List<CategoryItem> _categories = [];
  List<TransactionItem> _transactions = [];
  List<SavingsGoal> _goals = [];
  List<DebtItem> _debts = [];
  List<GoldHolding> _gold = [];
  List<RecurringRule> _recurring = [];

  String _searchQuery = '';
  String _filterType = 'all';
  final _quickCtrl = TextEditingController();
  final _fmt = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  final _uuid = const Uuid();

  @override
  void initState() {
    super.initState();
    _reloadData();
  }

  Future<void> _reloadData() async {
    await DbHelper.instance.processDueRecurringRules();
    final w = await DbHelper.instance.getWallets();
    final pk = await DbHelper.instance.getPockets();
    final c = await DbHelper.instance.getCategories();
    final t = await DbHelper.instance.getTransactions();
    final g = await DbHelper.instance.getGoals();
    final d = await DbHelper.instance.getDebts();
    final au = await DbHelper.instance.getGoldHoldings();
    final r = await DbHelper.instance.getRecurringRules();
    if (!mounted) return;
    setState(() {
      _wallets = w; _pockets = pk; _categories = c; _transactions = t;
      _goals = g; _debts = d; _gold = au; _recurring = r; _loading = false;
    });
  }

  String _money(double val) => _privacyMode ? 'Rp ••••••' : _fmt.format(val);
  double get _walletTotal => _wallets.fold(0.0, (s, w) => s + w.currentBalance);
  double get _goldTotal => _gold.fold(0.0, (s, g) => s + g.currentValue);
  double get _recvTotal => _debts.where((d) => d.kind == 'receivable').fold(0.0, (s, d) => s + d.remaining);
  double get _debtTotal => _debts.where((d) => d.kind == 'debt').fold(0.0, (s, d) => s + d.remaining);
  double get _netWorth => _walletTotal + _goldTotal + _recvTotal - _debtTotal;

  double _monthlyTotal(String type) {
    final now = DateTime.now();
    return _transactions.where((t) {
      final dt = DateTime.parse(t.date).toLocal();
      return t.type == type && dt.year == now.year && dt.month == now.month;
    }).fold(0.0, (s, t) => s + t.amount);
  }

  String _walletName(String? id) => _wallets.where((w) => w.id == id).firstOrNull?.name ?? '-';
  String _categoryName(String? id) => _categories.where((c) => c.id == id).firstOrNull?.name ?? 'Tanpa Kategori';
  String _pocketName(String? id) => _pockets.where((pk) => pk.id == id).firstOrNull?.name ?? '';

  Future<void> _submitQuickEntry() async {
    if (_wallets.isEmpty) return;
    final parsed = QuickParser.parse(_quickCtrl.text, _categories);
    if (parsed == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Contoh: "kopi 25rb" atau "gaji 5jt"')));
      return;
    }
    final now = DateTime.now().toUtc().toIso8601String();
    await DbHelper.instance.upsertTransaction(TransactionItem(id: _uuid.v4(), walletId: _wallets.first.id, categoryId: parsed.categoryId, type: parsed.type, amount: parsed.amount, note: parsed.note, date: now, updatedAt: now));
    _quickCtrl.clear();
    await _reloadData();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Tercatat: ${parsed.note} (${_fmt.format(parsed.amount)})')));
  }

  @override
  Widget build(BuildContext context) {
    final isDesktop = MediaQuery.of(context).size.width >= 800;
    final pages = [
      _buildDashboard(),
      _buildTransactionsPage(),
      AssetsPage(wallets: _wallets, pockets: _pockets, categories: _categories, transactions: _transactions, goals: _goals, debts: _debts, gold: _gold, recurring: _recurring, money: _money, onReload: _reloadData),
      SettingsPage(wallets: _wallets, money: _money, onReload: _reloadData, onServerChanged: () => setState(() {})),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('DompetMe', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(icon: Icon(_privacyMode ? Icons.visibility_off : Icons.visibility), onPressed: () => setState(() => _privacyMode = !_privacyMode)),
          IconButton(icon: Icon(widget.themeMode == ThemeMode.dark ? Icons.light_mode : Icons.dark_mode), onPressed: widget.onToggleTheme),
          if (SelfHostServer.instance.isRunning)
            Padding(padding: const EdgeInsets.only(right: 12), child: Chip(avatar: const Icon(Icons.dns, size: 16, color: Colors.green), label: Text(':${SelfHostServer.instance.port}'))),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Row(children: [
              if (isDesktop)
                NavigationRail(
                  selectedIndex: _tabIndex,
                  onDestinationSelected: (i) => setState(() => _tabIndex = i),
                  labelType: NavigationRailLabelType.all,
                  destinations: const [
                    NavigationRailDestination(icon: Icon(Icons.dashboard_outlined), selectedIcon: Icon(Icons.dashboard), label: Text('Beranda')),
                    NavigationRailDestination(icon: Icon(Icons.receipt_long_outlined), selectedIcon: Icon(Icons.receipt_long), label: Text('Transaksi')),
                    NavigationRailDestination(icon: Icon(Icons.savings_outlined), selectedIcon: Icon(Icons.savings), label: Text('Aset & Target')),
                    NavigationRailDestination(icon: Icon(Icons.dns_outlined), selectedIcon: Icon(Icons.dns), label: Text('Host & GitHub')),
                  ],
                ),
              Expanded(child: pages[_tabIndex]),
            ]),
      bottomNavigationBar: isDesktop
          ? null
          : NavigationBar(
              selectedIndex: _tabIndex,
              onDestinationSelected: (i) => setState(() => _tabIndex = i),
              destinations: const [
                NavigationDestination(icon: Icon(Icons.dashboard), label: 'Beranda'),
                NavigationDestination(icon: Icon(Icons.receipt_long), label: 'Transaksi'),
                NavigationDestination(icon: Icon(Icons.savings), label: 'Aset & Target'),
                NavigationDestination(icon: Icon(Icons.dns), label: 'Host & GitHub'),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(onPressed: _showAddTransactionSheet, icon: const Icon(Icons.add), label: const Text('Catat')),
    );
  }

  Widget _buildDashboard() {
    final lowPockets = _pockets.where((pk) => pk.monthlyBudget > 0 && pk.currentBalance <= pk.lowThreshold).toList();
    return RefreshIndicator(
      onRefresh: _reloadData,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(children: [
                const Icon(Icons.bolt, color: Colors.amber),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: _quickCtrl, decoration: const InputDecoration(hintText: 'Catat cepat: "kopi 25rb" atau "gaji 8jt"', border: InputBorder.none), onSubmitted: (_) => _submitQuickEntry())),
                FilledButton.tonal(onPressed: _submitQuickEntry, child: const Text('Simpan')),
              ]),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            color: Theme.of(context).colorScheme.primaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Total Kekayaan Bersih (Net Worth)'),
                const SizedBox(height: 4),
                Text(_money(_netWorth), style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text('Dompet ${_money(_walletTotal)} • Emas ${_money(_goldTotal)} • Piutang ${_money(_recvTotal)} • Utang ${_money(_debtTotal)}', style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 14),
                Row(children: [
                  Expanded(child: _pill('Pemasukan (Bln Ini)', _monthlyTotal('income'), Colors.green)),
                  const SizedBox(width: 12),
                  Expanded(child: _pill('Pengeluaran (Bln Ini)', _monthlyTotal('expense'), Colors.red)),
                ]),
              ]),
            ),
          ),
          if (lowPockets.isNotEmpty) ...[
            const SizedBox(height: 12),
            Card(color: Colors.orange.withValues(alpha: 0.15), child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const Row(children: [Icon(Icons.warning_amber, color: Colors.orange), SizedBox(width: 8), Text('Peringatan Kantong Menipis', style: TextStyle(fontWeight: FontWeight.bold))]),
              ...lowPockets.map((pk) => Text('• ${pk.name}: sisa ${_money(pk.currentBalance)}')),
            ]))),
          ],
          const SizedBox(height: 18),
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
                return SizedBox(width: 185, child: Card(child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Row(children: [CircleAvatar(radius: 6, backgroundColor: Color(w.colorValue)), const SizedBox(width: 8), Expanded(child: Text(w.name, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)))]),
                  Text(_money(w.currentBalance), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                  Text(w.type, style: Theme.of(context).textTheme.bodySmall),
                ]))));
              },
            ),
          ),
          const SizedBox(height: 18),
          Text('Transaksi Terbaru', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          if (_transactions.isEmpty) const Card(child: Padding(padding: EdgeInsets.all(24), child: Center(child: Text('Belum ada transaksi.')))) else ..._transactions.take(10).map(_txTile),
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  Widget _pill(String title, double val, Color color) => Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(10)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, style: const TextStyle(fontSize: 11)), const SizedBox(height: 4), Text(_money(val), style: TextStyle(fontWeight: FontWeight.bold, color: color))]),
      );

  Widget _txTile(TransactionItem t) {
    final isInc = t.type == 'income', isTrf = t.type == 'transfer';
    final color = isInc ? Colors.green : (isTrf ? Colors.blue : Colors.red);
    final prefix = isInc ? '+' : (isTrf ? '⇄ ' : '-');
    final title = isTrf ? 'Transfer: ${_walletName(t.walletId)} → ${_walletName(t.toWalletId)}' : _categoryName(t.categoryId);
    final pk = _pocketName(t.pocketId);
    final dateStr = DateFormat('dd MMM yyyy, HH:mm').format(DateTime.parse(t.date).toLocal());

    return Card(
      child: ListTile(
        leading: CircleAvatar(backgroundColor: color.withValues(alpha: 0.15), child: Icon(isInc ? Icons.arrow_downward : (isTrf ? Icons.swap_horiz : Icons.arrow_upward), color: color)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('${t.note.isNotEmpty ? '${t.note} • ' : ''}${_walletName(t.walletId)}${pk.isNotEmpty ? ' ($pk)' : ''} • $dateStr', maxLines: 2, overflow: TextOverflow.ellipsis),
        trailing: Text('$prefix${_money(t.amount)}', style: TextStyle(fontWeight: FontWeight.bold, color: color)),
        onLongPress: () async {
          final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: const Text('Hapus transaksi?'), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Hapus'))]));
          if (ok == true) { await DbHelper.instance.softDelete('transactions', t.id); _reloadData(); }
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

    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(12),
        child: Column(children: [
          Row(children: [
            Expanded(child: TextField(decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Cari catatan atau kategori...', border: OutlineInputBorder(), isDense: true), onChanged: (v) => setState(() => _searchQuery = v))),
            const SizedBox(width: 8),
            IconButton.filledTonal(tooltip: 'Ekspor CSV', icon: const Icon(Icons.table_view), onPressed: _exportCsv),
          ]),
          const SizedBox(height: 8),
          SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
            for (final e in const {'all': 'Semua', 'expense': 'Pengeluaran', 'income': 'Pemasukan', 'transfer': 'Transfer'}.entries)
              Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text(e.value), selected: _filterType == e.key, onSelected: (_) => setState(() => _filterType = e.key))),
          ])),
        ]),
      ),
      Expanded(child: ListView.builder(padding: const EdgeInsets.fromLTRB(12, 0, 12, 80), itemCount: filtered.length, itemBuilder: (_, i) => _txTile(filtered[i]))),
    ]);
  }

  Future<void> _exportCsv() async {
    final buf = StringBuffer('Tanggal,Tipe,Dompet,Kategori,Nominal,BiayaAdmin,Catatan\n');
    for (final t in _transactions) {
      buf.writeln('${t.date},${t.type},"${_walletName(t.walletId)}","${_categoryName(t.categoryId)}",${t.amount},${t.adminFee},"${t.note.replaceAll('"', '""')}"');
    }
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'dompetme_export_${DateTime.now().millisecondsSinceEpoch}.csv'));
    await file.writeAsString(buf.toString());
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('CSV diekspor: ${file.path}')));
  }

  Future<void> _showAddTransactionSheet() async {
    if (_wallets.isEmpty) return;
    String txType = 'expense', walletId = _wallets.first.id;
    String? toWalletId = _wallets.length > 1 ? _wallets[1].id : _wallets.first.id, pocketId, categoryId = _categories.where((c) => c.type == 'expense').firstOrNull?.id;
    final amountCtrl = TextEditingController(), adminCtrl = TextEditingController(text: '0'), noteCtrl = TextEditingController();

    await showModalBottomSheet(context: context, isScrollControlled: true, builder: (ctx) => StatefulBuilder(builder: (ctx, setSheet) {
      final cats = _categories.where((c) => c.type == txType).toList();
      if (txType != 'transfer' && (categoryId == null || !cats.any((c) => c.id == categoryId))) categoryId = cats.firstOrNull?.id;
      final walletPockets = _pockets.where((pk) => pk.walletId == walletId).toList();
      if (pocketId != null && !walletPockets.any((pk) => pk.id == pocketId)) pocketId = null;

      return Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
        child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          SegmentedButton<String>(segments: const [ButtonSegment(value: 'expense', label: Text('Keluar')), ButtonSegment(value: 'income', label: Text('Masuk')), ButtonSegment(value: 'transfer', label: Text('Transfer'))], selected: {txType}, onSelectionChanged: (s) => setSheet(() => txType = s.first)),
          const SizedBox(height: 12),
          TextField(controller: amountCtrl, keyboardType: TextInputType.number, autofocus: true, decoration: const InputDecoration(labelText: 'Nominal (Rp)', border: OutlineInputBorder())),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(initialValue: walletId, decoration: InputDecoration(labelText: txType == 'transfer' ? 'Dari Dompet' : 'Dompet', border: const OutlineInputBorder()), items: _wallets.map((w) => DropdownMenuItem(value: w.id, child: Text(w.name))).toList(), onChanged: (v) => setSheet(() => walletId = v!)),
          if (walletPockets.isNotEmpty && txType != 'transfer') ...[
            const SizedBox(height: 10),
            DropdownButtonFormField<String?>(initialValue: pocketId, decoration: const InputDecoration(labelText: 'Kantong / Pos (Opsional)', border: OutlineInputBorder()), items: [const DropdownMenuItem<String?>(value: null, child: Text('Tanpa Kantong')), ...walletPockets.map((pk) => DropdownMenuItem<String?>(value: pk.id, child: Text(pk.name)))], onChanged: (v) => setSheet(() => pocketId = v)),
          ],
          const SizedBox(height: 10),
          if (txType == 'transfer') ...[
            DropdownButtonFormField<String>(initialValue: toWalletId, decoration: const InputDecoration(labelText: 'Ke Dompet', border: OutlineInputBorder()), items: _wallets.map((w) => DropdownMenuItem(value: w.id, child: Text(w.name))).toList(), onChanged: (v) => setSheet(() => toWalletId = v)),
            const SizedBox(height: 10),
            TextField(controller: adminCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Biaya Admin', border: OutlineInputBorder())),
          ] else
            DropdownButtonFormField<String>(initialValue: categoryId, decoration: const InputDecoration(labelText: 'Kategori', border: OutlineInputBorder()), items: cats.map((c) => DropdownMenuItem(value: c.id, child: Text(c.name))).toList(), onChanged: (v) => setSheet(() => categoryId = v)),
          const SizedBox(height: 10),
          TextField(controller: noteCtrl, decoration: const InputDecoration(labelText: 'Catatan', border: OutlineInputBorder())),
          const SizedBox(height: 14),
          SizedBox(width: double.infinity, child: FilledButton(onPressed: () async {
            final amt = double.tryParse(amountCtrl.text) ?? 0;
            if (amt <= 0) return;
            final now = DateTime.now().toUtc().toIso8601String();
            await DbHelper.instance.upsertTransaction(TransactionItem(id: _uuid.v4(), walletId: walletId, toWalletId: txType == 'transfer' ? toWalletId : null, pocketId: txType == 'transfer' ? null : pocketId, categoryId: txType == 'transfer' ? null : categoryId, type: txType, amount: amt, adminFee: txType == 'transfer' ? (double.tryParse(adminCtrl.text) ?? 0) : 0, note: noteCtrl.text.trim(), date: now, updatedAt: now));
            if (ctx.mounted) Navigator.pop(ctx);
            _reloadData();
          }, child: const Text('Simpan Transaksi'))),
        ])),
      );
    }));
  }
}
