import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import 'database/db_helper.dart';
import 'models/finance_models.dart';
import 'pages/assets_page.dart';
import 'pages/lock_screen.dart';
import 'pages/settings_page.dart';
import 'services/auth_service.dart';
import 'services/self_host_server.dart';
import 'services/update_service.dart';
import 'utils/app_strings.dart';
import 'utils/quick_parser.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DbHelper.instance.database;
  await DbHelper.instance.processDueRecurringRules();
  final savedLang = await DbHelper.instance.getSetting('app_lang') ?? 'id';
  final savedTheme = await DbHelper.instance.getSetting('app_theme') ?? 'system';
  runApp(DompetMeApp(initialLang: savedLang, initialTheme: savedTheme));
}

class DompetMeApp extends StatefulWidget {
  final String initialLang;
  final String initialTheme;
  const DompetMeApp({super.key, this.initialLang = 'id', this.initialTheme = 'system'});
  @override
  State<DompetMeApp> createState() => _DompetMeAppState();
}

class _DompetMeAppState extends State<DompetMeApp> {
  late ThemeMode _themeMode = switch (widget.initialTheme) {
    'dark' => ThemeMode.dark,
    'light' => ThemeMode.light,
    _ => ThemeMode.system,
  };
  late String _lang = widget.initialLang;

  ThemeData _buildTheme(Brightness brightness) {
    final isDark = brightness == Brightness.dark;
    final cs = ColorScheme.fromSeed(seedColor: const Color(0xFF0F766E), brightness: brightness);
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'PlusJakartaSans',
      colorScheme: cs,
      scaffoldBackgroundColor: isDark ? const Color(0xFF0B1118) : const Color(0xFFF6F8FA),
      cardTheme: CardThemeData(
        elevation: 0,
        margin: const EdgeInsets.only(bottom: 8),
        color: isDark ? const Color(0xFF131B24) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.45))),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        isDense: true,
        fillColor: isDark ? const Color(0xFF1B2531) : const Color(0xFFF1F5F9),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'DompetMe',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(Brightness.light),
      darkTheme: _buildTheme(Brightness.dark),
      themeMode: _themeMode,
      builder: (ctx, child) => Directionality(
        textDirection: _lang == 'ar' ? TextDirection.rtl : TextDirection.ltr,
        child: child ?? const SizedBox.shrink(),
      ),
      home: HomeShell(
        themeMode: _themeMode,
        lang: _lang,
        onChangeLang: (code) async {
          await DbHelper.instance.setSetting('app_lang', code);
          setState(() => _lang = code);
        },
        onToggleTheme: () async {
          final isCurrentlyDark = _themeMode == ThemeMode.dark ||
              (_themeMode == ThemeMode.system &&
                  WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark);
          final next = isCurrentlyDark ? ThemeMode.light : ThemeMode.dark;
          await DbHelper.instance.setSetting('app_theme', next == ThemeMode.dark ? 'dark' : 'light');
          setState(() => _themeMode = next);
        },
      ),
    );
  }
}

class HomeShell extends StatefulWidget {
  final ThemeMode themeMode;
  final String lang;
  final ValueChanged<String> onChangeLang;
  final VoidCallback onToggleTheme;

  const HomeShell({super.key, required this.themeMode, required this.lang, required this.onChangeLang, required this.onToggleTheme});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with WidgetsBindingObserver {
  int _tabIndex = 0;
  bool _privacyMode = false, _loading = true, _locked = false, _updateChecked = false;
  UserAccount? _account;

  List<Wallet> _wallets = [];
  List<Pocket> _pockets = [];
  List<CategoryItem> _categories = [];
  List<TransactionItem> _transactions = [];
  List<SavingsGoal> _goals = [];
  List<DebtItem> _debts = [];
  List<GoldHolding> _gold = [];
  List<RecurringRule> _recurring = [];

  String _searchQuery = '', _filterType = 'all';
  final _quickCtrl = TextEditingController();
  final _uuid = const Uuid();

  String t(String k) => L10n.t(widget.lang, k);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initLockAndData();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    if (state == AppLifecycleState.paused && !AuthService.instance.isPromptOpen) {
      if (await AuthService.instance.isLockEnabled() && mounted) setState(() => _locked = true);
    }
  }

  Future<void> _initLockAndData() async {
    final locked = await AuthService.instance.isLockEnabled();
    if (mounted) setState(() => _locked = locked);
    await _reloadData();
    if (!locked) _checkUpdateAuto();
  }

  Future<void> _checkUpdateAuto() async {
    if (_updateChecked || _locked) return;
    _updateChecked = true;
    await Future.delayed(const Duration(seconds: 2));
    if (!mounted || _locked) return;
    final info = await UpdateService.checkForUpdate();
    if (info == null || !mounted || _locked) return;
    final skipped = await DbHelper.instance.getSetting('skipped_update_version');
    if (skipped != info.version && mounted && !_locked) {
      await UpdateService.showUpdateDialog(context, widget.lang, info);
    }
  }

  Future<void> _reloadData() async {
    await DbHelper.instance.processDueRecurringRules();
    final w = await DbHelper.instance.getWallets();
    final pk = await DbHelper.instance.getPockets();
    final c = await DbHelper.instance.getCategories();
    final tx = await DbHelper.instance.getTransactions();
    final g = await DbHelper.instance.getGoals();
    final d = await DbHelper.instance.getDebts();
    final au = await DbHelper.instance.getGoldHoldings();
    final r = await DbHelper.instance.getRecurringRules();
    final acc = await AuthService.instance.getSavedAccount();
    if (!mounted) return;
    setState(() {
      _wallets = w; _pockets = pk; _categories = c; _transactions = tx;
      _goals = g; _debts = d; _gold = au; _recurring = r; _account = acc; _loading = false;
    });
  }

  String _money(double val) => _privacyMode ? L10n.maskedMoney(widget.lang) : L10n.formatMoney(widget.lang, val);
  double get _walletTotal => _wallets.fold(0.0, (s, w) => s + w.currentBalance);
  double get _goldTotal => _gold.fold(0.0, (s, g) => s + g.currentValue);
  double get _recvTotal => _debts.where((d) => d.kind == 'receivable').fold(0.0, (s, d) => s + d.remaining);
  double get _debtTotal => _debts.where((d) => d.kind == 'debt').fold(0.0, (s, d) => s + d.remaining);
  double get _netWorth => _walletTotal + _goldTotal + _recvTotal - _debtTotal;

  double _monthlyTotal(String type) {
    final now = DateTime.now();
    return _transactions.where((tx) {
      final dt = DateTime.parse(tx.date).toLocal();
      return tx.type == type && dt.year == now.year && dt.month == now.month;
    }).fold(0.0, (s, tx) => s + tx.amount);
  }

  String _walletName(String? id) { final n = _wallets.where((w) => w.id == id).firstOrNull?.name; return n == null ? '-' : L10n.translateWallet(widget.lang, n); }
  String _categoryName(String? id) { final n = _categories.where((c) => c.id == id).firstOrNull?.name; return n == null ? t('category') : L10n.translateCategory(widget.lang, n); }

  Future<void> _submitQuickEntry() async {
    if (_wallets.isEmpty) return;
    final parsed = QuickParser.parse(_quickCtrl.text, _categories);
    if (parsed == null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t('quick_example'))));
      return;
    }
    final now = DateTime.now().toUtc().toIso8601String();
    await DbHelper.instance.upsertTransaction(TransactionItem(
      id: _uuid.v4(), walletId: _wallets.first.id, categoryId: parsed.categoryId,
      type: parsed.type, amount: parsed.amount, note: parsed.note, date: now, updatedAt: now,
    ));
    _quickCtrl.clear();
    await _reloadData();
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${t('saved_msg')}: ${parsed.note}')));
  }

  @override
  Widget build(BuildContext context) {
    if (_locked) return LockScreen(lang: widget.lang, onUnlocked: () { setState(() => _locked = false); _checkUpdateAuto(); });
    final isDesktop = MediaQuery.of(context).size.width >= 800;
    final pages = [
      _buildDashboard(),
      _buildTransactionsPage(),
      AssetsPage(lang: widget.lang, wallets: _wallets, pockets: _pockets, categories: _categories, transactions: _transactions, goals: _goals, debts: _debts, gold: _gold, recurring: _recurring, money: _money, onReload: _reloadData),
      SettingsPage(lang: widget.lang, onChangeLang: widget.onChangeLang, wallets: _wallets, money: _money, onReload: _reloadData, onServerChanged: () => setState(() {}), onLockNow: () => setState(() => _locked = true)),
    ];

    return Scaffold(
      appBar: AppBar(
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        title: Row(children: [
          ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.asset('assets/icon.png', width: 28, height: 28)),
          const SizedBox(width: 10),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('DompetMe', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
            if (_account != null) Text(_account!.email, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 11)),
          ]),
        ]),
        actions: [
          if (SelfHostServer.instance.isRunning) const Padding(padding: EdgeInsets.only(right: 4), child: Icon(Icons.circle, size: 10, color: Colors.green)),
          IconButton(tooltip: t('language'), icon: const Icon(Icons.language), onPressed: () => L10n.showPicker(context, widget.lang, widget.onChangeLang)),
          IconButton(icon: Icon(_privacyMode ? Icons.visibility_off_outlined : Icons.visibility_outlined), onPressed: () => setState(() => _privacyMode = !_privacyMode)),
          IconButton(icon: Icon(Theme.of(context).brightness == Brightness.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined), onPressed: widget.onToggleTheme),
          const SizedBox(width: 4),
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
                  destinations: [
                    NavigationRailDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home), label: Text(t('home'))),
                    NavigationRailDestination(icon: const Icon(Icons.receipt_long_outlined), selectedIcon: const Icon(Icons.receipt_long), label: Text(t('transactions'))),
                    NavigationRailDestination(icon: const Icon(Icons.savings_outlined), selectedIcon: const Icon(Icons.savings), label: Text(t('assets'))),
                    NavigationRailDestination(icon: const Icon(Icons.tune_outlined), selectedIcon: const Icon(Icons.tune), label: Text(t('settings'))),
                  ],
                ),
              Expanded(
                child: Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 900), child: pages[_tabIndex]),
                ),
              ),
            ]),
      bottomNavigationBar: isDesktop
          ? null
          : NavigationBar(
              selectedIndex: _tabIndex,
              onDestinationSelected: (i) => setState(() => _tabIndex = i),
              destinations: [
                NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home), label: t('home')),
                NavigationDestination(icon: const Icon(Icons.receipt_long_outlined), selectedIcon: const Icon(Icons.receipt_long), label: t('transactions')),
                NavigationDestination(icon: const Icon(Icons.savings_outlined), selectedIcon: const Icon(Icons.savings), label: t('assets')),
                NavigationDestination(icon: const Icon(Icons.tune_outlined), selectedIcon: const Icon(Icons.tune), label: t('settings')),
              ],
            ),
      floatingActionButton: FloatingActionButton.extended(onPressed: _showAddTransactionSheet, icon: const Icon(Icons.add), label: Text(t('record'))),
    );
  }

  Widget _buildDashboard() {
    final lowPockets = _pockets.where((pk) => pk.monthlyBudget > 0 && pk.currentBalance <= pk.lowThreshold).toList();
    return RefreshIndicator(
      onRefresh: _reloadData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF113534) : const Color(0xFF0F766E),
              border: Border.all(color: const Color(0xFF14B8A6).withValues(alpha: 0.35)),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('net_worth'), style: const TextStyle(color: Colors.white70, fontSize: 13)),
              const SizedBox(height: 4),
              Text(_money(_netWorth), style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              Row(children: [
                Expanded(child: _heroStat(t('income'), _monthlyTotal('income'), Icons.south_west)),
                const SizedBox(width: 10),
                Expanded(child: _heroStat(t('expense'), _monthlyTotal('expense'), Icons.north_east)),
              ]),
            ]),
          ),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _quickActionBtn(t('out_short'), Icons.north_east, Colors.redAccent, () => _showAddTransactionSheet(initialType: 'expense'))),
            const SizedBox(width: 8),
            Expanded(child: _quickActionBtn(t('in_short'), Icons.south_west, Colors.teal, () => _showAddTransactionSheet(initialType: 'income'))),
            const SizedBox(width: 8),
            Expanded(child: _quickActionBtn(t('transfer'), Icons.swap_horiz, Colors.blue, () => _showAddTransactionSheet(initialType: 'transfer'))),
          ]),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(children: [
                const Icon(Icons.bolt, color: Colors.amber, size: 20),
                const SizedBox(width: 8),
                Expanded(child: TextField(controller: _quickCtrl, decoration: InputDecoration(hintText: t('quick_hint'), filled: false, border: InputBorder.none), onSubmitted: (_) => _submitQuickEntry())),
                IconButton.filledTonal(onPressed: _submitQuickEntry, icon: const Icon(Icons.send, size: 18)),
              ]),
            ),
          ),
          if (lowPockets.isNotEmpty)
            Card(color: Colors.orange.withValues(alpha: 0.12), child: ListTile(dense: true, leading: const Icon(Icons.warning_amber_rounded, color: Colors.orange), title: Text('${t('low_pockets')}: ${lowPockets.map((e) => L10n.translatePocket(widget.lang, e.name)).join(', ')}'))),
          const SizedBox(height: 14),
          Text(t('wallets'), style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          SizedBox(
            height: 86,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _wallets.length,
              separatorBuilder: (_, _) => const SizedBox(width: 10),
              itemBuilder: (_, i) {
                final w = _wallets[i];
                return SizedBox(width: 165, child: Card(margin: EdgeInsets.zero, child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Row(children: [CircleAvatar(radius: 5, backgroundColor: Color(w.colorValue)), const SizedBox(width: 6), Expanded(child: Text(L10n.translateWallet(widget.lang, w.name), overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12)))]),
                  Text(_money(w.currentBalance), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                ]))));
              },
            ),
          ),
          const SizedBox(height: 18),
          Text(t('recent_tx'), style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          if (_transactions.isEmpty) Card(child: Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(t('no_tx'))))) else ..._transactions.take(6).map(_txTile),
        ],
      ),
    );
  }

    Widget _quickActionBtn(String label, IconData icon, Color color, VoidCallback onTap) => Material(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Column(children: [
              Icon(icon, color: color, size: 22),
              const SizedBox(height: 4),
              Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12)),
            ]),
          ),
        ),
      );

  Widget _heroStat(String label, double val, IconData icon) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          Icon(icon, color: Colors.white, size: 16),
          const SizedBox(width: 8),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
            Text(_money(val), overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
          ])),
        ]),
      );

  Widget _txTile(TransactionItem tx) {
    final isInc = tx.type == 'income', isTrf = tx.type == 'transfer';
    final color = isInc ? Colors.teal : (isTrf ? Colors.blue : Colors.redAccent);
    final prefix = isInc ? '+' : (isTrf ? '⇄ ' : '-');
    final title = isTrf ? '${_walletName(tx.walletId)} → ${_walletName(tx.toWalletId)}' : _categoryName(tx.categoryId);
    final dateStr = DateFormat('dd MMM, HH:mm').format(DateTime.parse(tx.date).toLocal());

    return Card(
      child: ListTile(
        leading: CircleAvatar(backgroundColor: color.withValues(alpha: 0.12), child: Icon(isInc ? Icons.south_west : (isTrf ? Icons.swap_horiz : Icons.north_east), color: color, size: 18)),
        title: Text(tx.note.isNotEmpty ? tx.note : title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('$title • ${_walletName(tx.walletId)} • $dateStr', maxLines: 1, overflow: TextOverflow.ellipsis),
        trailing: Text('$prefix${_money(tx.amount)}', style: TextStyle(fontWeight: FontWeight.bold, color: color)),
        onLongPress: () async {
          final ok = await showDialog<bool>(context: context, builder: (ctx) => AlertDialog(title: Text(t('delete_tx_q')), actions: [TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(t('cancel'))), FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(t('delete')))]));
          if (ok == true) { await DbHelper.instance.softDelete('transactions', tx.id); _reloadData(); }
        },
      ),
    );
  }

  Widget _buildTransactionsPage() {
    final filtered = _transactions.where((tx) {
      if (_filterType != 'all' && tx.type != _filterType) return false;
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        if (!tx.note.toLowerCase().contains(q) && !_categoryName(tx.categoryId).toLowerCase().contains(q)) return false;
      }
      return true;
    }).toList();

    return Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Column(children: [
          Row(children: [
            Expanded(child: TextField(decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: t('search_tx')), onChanged: (v) => setState(() => _searchQuery = v))),
            const SizedBox(width: 8),
            IconButton.filledTonal(icon: const Icon(Icons.table_view), onPressed: _exportCsv),
          ]),
          const SizedBox(height: 8),
          SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(children: [
            for (final e in {'all': t('all'), 'expense': t('out_short'), 'income': t('in_short'), 'transfer': t('transfer')}.entries)
              Padding(padding: const EdgeInsets.only(right: 8), child: ChoiceChip(label: Text(e.value), selected: _filterType == e.key, onSelected: (_) => setState(() => _filterType = e.key))),
          ])),
        ]),
      ),
      Expanded(child: ListView.builder(padding: const EdgeInsets.fromLTRB(16, 0, 16, 90), itemCount: filtered.length, itemBuilder: (_, i) => _txTile(filtered[i]))),
    ]);
  }

  Future<void> _exportCsv() async {
    final buf = StringBuffer('Tanggal,Tipe,Dompet,Kategori,Nominal,BiayaAdmin,Catatan\n');
    for (final tx in _transactions) {
      buf.writeln('${tx.date},${tx.type},"${_walletName(tx.walletId)}","${_categoryName(tx.categoryId)}",${tx.amount},${tx.adminFee},"${tx.note.replaceAll('"', '""')}"');
    }
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'dompetme_export_${DateTime.now().millisecondsSinceEpoch}.csv'));
    await file.writeAsString(buf.toString());
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${t('csv_exported')}: ${file.path}')));
  }

  Future<void> _showAddTransactionSheet({String initialType = 'expense'}) async {
    if (_wallets.isEmpty) return;
    String txType = initialType, walletId = _wallets.first.id;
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
          SegmentedButton<String>(segments: [ButtonSegment(value: 'expense', label: Text(t('out_short'))), ButtonSegment(value: 'income', label: Text(t('in_short'))), ButtonSegment(value: 'transfer', label: Text(t('transfer')))], selected: {txType}, onSelectionChanged: (s) => setSheet(() => txType = s.first)),
          const SizedBox(height: 12),
          TextField(controller: amountCtrl, keyboardType: TextInputType.number, autofocus: true, decoration: InputDecoration(labelText: '${t('amount')} (${L10n.currencySymbol(widget.lang).trim()})')),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(initialValue: walletId, decoration: InputDecoration(labelText: txType == 'transfer' ? t('from_wallet') : t('wallet')), items: _wallets.map((w) => DropdownMenuItem(value: w.id, child: Text(L10n.translateWallet(widget.lang, w.name)))).toList(), onChanged: (v) => setSheet(() => walletId = v!)),
          if (walletPockets.isNotEmpty && txType != 'transfer') ...[
            const SizedBox(height: 10),
            DropdownButtonFormField<String?>(initialValue: pocketId, decoration: InputDecoration(labelText: t('pocket_opt')), items: [DropdownMenuItem<String?>(value: null, child: Text(t('no_pocket'))), ...walletPockets.map((pk) => DropdownMenuItem<String?>(value: pk.id, child: Text(L10n.translatePocket(widget.lang, pk.name))))], onChanged: (v) => setSheet(() => pocketId = v)),
          ],
          const SizedBox(height: 10),
          if (txType == 'transfer') ...[
            DropdownButtonFormField<String>(initialValue: toWalletId, decoration: InputDecoration(labelText: t('to_wallet')), items: _wallets.map((w) => DropdownMenuItem(value: w.id, child: Text(L10n.translateWallet(widget.lang, w.name)))).toList(), onChanged: (v) => setSheet(() => toWalletId = v)),
            const SizedBox(height: 10),
            TextField(controller: adminCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: t('admin_fee'))),
          ] else
            DropdownButtonFormField<String>(initialValue: categoryId, decoration: InputDecoration(labelText: t('category')), items: cats.map((c) => DropdownMenuItem(value: c.id, child: Text(L10n.translateCategory(widget.lang, c.name)))).toList(), onChanged: (v) => setSheet(() => categoryId = v)),
          const SizedBox(height: 10),
          TextField(controller: noteCtrl, decoration: InputDecoration(labelText: t('note'))),
          const SizedBox(height: 14),
          SizedBox(width: double.infinity, child: FilledButton(onPressed: () async {
            final amt = double.tryParse(amountCtrl.text) ?? 0;
            if (amt <= 0) return;
            final now = DateTime.now().toUtc().toIso8601String();
            await DbHelper.instance.upsertTransaction(TransactionItem(id: _uuid.v4(), walletId: walletId, toWalletId: txType == 'transfer' ? toWalletId : null, pocketId: txType == 'transfer' ? null : pocketId, categoryId: txType == 'transfer' ? null : categoryId, type: txType, amount: amt, adminFee: txType == 'transfer' ? (double.tryParse(adminCtrl.text) ?? 0) : 0, note: noteCtrl.text.trim(), date: now, updatedAt: now));
            if (ctx.mounted) Navigator.pop(ctx);
            _reloadData();
          }, child: Text(t('save_tx')))),
        ])),
      );
    }));
  }
}
