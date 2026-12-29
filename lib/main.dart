import 'dart:io';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';

import 'database/db_helper.dart';
import 'models/finance_models.dart';
import 'pages/analytics_page.dart';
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
  final savedLang = await DbHelper.instance.getSetting('app_lang') ?? 'en';
  final savedTheme = await DbHelper.instance.getSetting('app_theme') ?? 'system';
  runApp(DompetMeApp(initialLang: savedLang, initialTheme: savedTheme));
}

class DompetMeApp extends StatefulWidget {
  final String initialLang;
  final String initialTheme;
  const DompetMeApp({super.key, this.initialLang = 'en', this.initialTheme = 'system'});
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
          final isDark = _themeMode == ThemeMode.dark ||
              (_themeMode == ThemeMode.system && WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark);
          final next = isDark ? ThemeMode.light : ThemeMode.dark;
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
  String get _cur => L10n.currencySymbol(widget.lang).trim();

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
  Wallet? _walletObj(String? id) => _wallets.where((w) => w.id == id).firstOrNull;
  Color _walletColor(String? id) => Color(_walletObj(id)?.colorValue ?? 0xFF0F766E);
  String _walletName(String? id) { final n = _walletObj(id)?.name; return n == null ? '-' : L10n.translateWallet(widget.lang, n); }
  String _categoryName(String? id) { final n = _categories.where((c) => c.id == id).firstOrNull?.name; return n == null ? t('category') : L10n.translateCategory(widget.lang, n); }

  double get _walletTotal => _wallets.fold(0.0, (s, w) => s + w.currentBalance);
  double get _goldTotal => _gold.fold(0.0, (s, g) => s + g.currentValue);
  double get _recvTotal => _debts.where((d) => d.kind == 'receivable').fold(0.0, (s, d) => s + d.remaining);
  double get _debtTotal => _debts.where((d) => d.kind == 'debt').fold(0.0, (s, d) => s + d.remaining);
  double get _netWorth => _walletTotal + _goldTotal + _recvTotal - _debtTotal;

  double _monthlyTotal(String type) {
    final now = DateTime.now();
    return _transactions.where((tx) { final dt = DateTime.parse(tx.date).toLocal(); return tx.type == type && dt.year == now.year && dt.month == now.month; }).fold(0.0, (s, tx) => s + tx.amount);
  }

  Future<void> _submitQuickEntry() async {
    if (_wallets.isEmpty) return;
    final parsed = QuickParser.parse(_quickCtrl.text, _categories);
    if (parsed == null) { ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t('quick_example')))); return; }
    final now = DateTime.now().toUtc().toIso8601String();
    await DbHelper.instance.upsertTransaction(TransactionItem(id: _uuid.v4(), walletId: _wallets.first.id, categoryId: parsed.categoryId, type: parsed.type, amount: parsed.amount, note: parsed.note, date: now, updatedAt: now));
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
      AnalyticsPage(lang: widget.lang, wallets: _wallets, transactions: _transactions, categories: _categories, money: _money),
      AssetsPage(lang: widget.lang, wallets: _wallets, pockets: _pockets, categories: _categories, transactions: _transactions, goals: _goals, debts: _debts, gold: _gold, recurring: _recurring, money: _money, onReload: _reloadData),
      SettingsPage(lang: widget.lang, onChangeLang: widget.onChangeLang, wallets: _wallets, money: _money, onReload: _reloadData, onServerChanged: () => setState(() {}), onLockNow: () => setState(() => _locked = true)),
    ];

    return Scaffold(
      appBar: AppBar(
        scrolledUnderElevation: 0,
        backgroundColor: Colors.transparent,
        title: Row(children: [
          ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.asset('assets/icon.png', width: 26, height: 26)),
          const SizedBox(width: 8),
          Flexible(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            const Text('DompetMe', overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
            if (_account != null) Text(_account!.email, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 10)),
          ])),
        ]),
        actions: [
          if (SelfHostServer.instance.isRunning) const Padding(padding: EdgeInsets.only(right: 2), child: Icon(Icons.circle, size: 8, color: Colors.green)),
          IconButton(icon: Icon(_privacyMode ? Icons.visibility_off_outlined : Icons.visibility_outlined), onPressed: () => setState(() => _privacyMode = !_privacyMode)),
          IconButton(icon: Icon(Theme.of(context).brightness == Brightness.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined), onPressed: widget.onToggleTheme),
          if (isDesktop)
            Padding(
              padding: const EdgeInsets.only(right: 12, left: 4),
              child: FilledButton.tonalIcon(onPressed: () => _showTxSheet(), icon: const Icon(Icons.add, size: 18), label: Text(t('record'))),
            )
          else
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton.filledTonal(tooltip: t('record'), icon: const Icon(Icons.add), onPressed: () => _showTxSheet()),
            ),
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
                    NavigationRailDestination(icon: const Icon(Icons.analytics_outlined), selectedIcon: const Icon(Icons.analytics), label: Text(t('tab_analytics'))),
                    NavigationRailDestination(icon: const Icon(Icons.wallet_outlined), selectedIcon: const Icon(Icons.wallet_rounded), label: Text(t('assets'))),
                    NavigationRailDestination(icon: const Icon(Icons.tune_outlined), selectedIcon: const Icon(Icons.tune), label: Text(t('settings'))),
                  ],
                ),
              Expanded(child: Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 920), child: pages[_tabIndex]))),
            ]),
      bottomNavigationBar: isDesktop
          ? null
          : NavigationBar(
              selectedIndex: _tabIndex,
              onDestinationSelected: (i) => setState(() => _tabIndex = i),
              destinations: [
                NavigationDestination(icon: const Icon(Icons.home_outlined), selectedIcon: const Icon(Icons.home), label: t('home')),
                NavigationDestination(icon: const Icon(Icons.receipt_long_outlined), selectedIcon: const Icon(Icons.receipt_long), label: t('transactions')),
                NavigationDestination(icon: const Icon(Icons.analytics_outlined), selectedIcon: const Icon(Icons.analytics), label: t('tab_analytics')),
                NavigationDestination(icon: const Icon(Icons.wallet_outlined), selectedIcon: const Icon(Icons.wallet_rounded), label: t('assets')),
                NavigationDestination(icon: const Icon(Icons.tune_outlined), selectedIcon: const Icon(Icons.tune), label: t('settings')),
              ],
            ),
    );
  }

  Widget _buildDashboard() {
    final lowPockets = _pockets.where((pk) => pk.monthlyBudget > 0 && pk.currentBalance <= pk.lowThreshold).toList();
    return RefreshIndicator(
      onRefresh: _reloadData,
      child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 40), children: [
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
            Text(_money(_netWorth), style: L10n.numStyle(size: 26, color: Colors.white)),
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
          Expanded(child: _quickActionBtn(t('out_short'), Icons.north_east, Colors.redAccent, () => _showTxSheet(initialType: 'expense'))),
          const SizedBox(width: 8),
          Expanded(child: _quickActionBtn(t('in_short'), Icons.south_west, Colors.teal, () => _showTxSheet(initialType: 'income'))),
          const SizedBox(width: 8),
          Expanded(child: _quickActionBtn(t('transfer'), Icons.swap_horiz, Colors.blue, () => _showTxSheet(initialType: 'transfer'))),
        ]),
        const SizedBox(height: 12),
        Card(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4), child: Row(children: [
          const Icon(Icons.bolt, color: Colors.amber, size: 20),
          const SizedBox(width: 8),
          Expanded(child: TextField(controller: _quickCtrl, decoration: InputDecoration(hintText: t('quick_hint'), filled: false, border: InputBorder.none), onSubmitted: (_) => _submitQuickEntry())),
          IconButton.filledTonal(onPressed: _submitQuickEntry, icon: const Icon(Icons.send, size: 18)),
        ]))),
        if (lowPockets.isNotEmpty)
          Card(color: Colors.orange.withValues(alpha: 0.12), child: ListTile(dense: true, leading: const Icon(Icons.warning_amber_rounded, color: Colors.orange), title: Text('${t('low_pockets')}: ${lowPockets.map((e) => L10n.translatePocket(widget.lang, e.name)).join(', ')}'))),
        const SizedBox(height: 14),
        Text(t('wallets'), style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        SizedBox(
          height: 92,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: _wallets.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (_, i) {
              final w = _wallets[i], wc = Color(w.colorValue);
              return SizedBox(width: 170, child: Card(
                margin: EdgeInsets.zero,
                color: wc.withValues(alpha: Theme.of(context).brightness == Brightness.dark ? 0.16 : 0.08),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: wc.withValues(alpha: 0.45), width: 1.2)),
                child: Padding(padding: const EdgeInsets.all(12), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Row(children: [Icon(Icons.wallet_rounded, size: 16, color: wc), const SizedBox(width: 6), Expanded(child: Text(L10n.translateWallet(widget.lang, w.name), overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: wc)))]),
                  Text(_money(w.currentBalance), overflow: TextOverflow.ellipsis, style: L10n.numStyle(size: 14, color: wc)),
                ])),
              ));
            },
          ),
        ),
        const SizedBox(height: 18),
        Text(t('recent_tx'), style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        if (_transactions.isEmpty) Card(child: Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(t('no_tx'))))) else ..._transactions.take(6).map(_txTile),
      ]),
    );
  }

  Widget _quickActionBtn(String label, IconData icon, Color color, VoidCallback onTap) => Material(
    color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(14),
    child: InkWell(borderRadius: BorderRadius.circular(14), onTap: onTap, child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Column(children: [Icon(icon, color: color, size: 22), const SizedBox(height: 4), Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12))]),
    )),
  );

  Widget _heroStat(String label, double val, IconData icon) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
    decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.22), borderRadius: BorderRadius.circular(12)),
    child: Row(children: [
      Icon(icon, color: Colors.white, size: 16), const SizedBox(width: 8),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        Text(_money(val), overflow: TextOverflow.ellipsis, style: L10n.numStyle(size: 13, color: Colors.white)),
      ])),
    ]),
  );

  Widget _txTile(TransactionItem tx) {
    final isInc = tx.type == 'income', isTrf = tx.type == 'transfer';
    final wc = _walletColor(tx.walletId);
    final tc = isInc ? Colors.teal : (isTrf ? Colors.blue : Colors.redAccent);
    final prefix = isInc ? '+' : (isTrf ? '⇄ ' : '-');
    final title = isTrf ? '${_walletName(tx.walletId)} → ${_walletName(tx.toWalletId)}' : _categoryName(tx.categoryId);
    final dateStr = DateFormat('dd MMM, HH:mm').format(DateTime.parse(tx.date).toLocal());

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: wc.withValues(alpha: 0.35))),
      child: ListTile(
        leading: CircleAvatar(backgroundColor: wc.withValues(alpha: 0.14), child: Icon(isInc ? Icons.south_west : (isTrf ? Icons.swap_horiz : Icons.north_east), color: wc, size: 18)),
        title: Text(tx.note.isNotEmpty ? tx.note : title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Row(children: [
          Container(width: 7, height: 7, decoration: BoxDecoration(color: wc, shape: BoxShape.circle)),
          const SizedBox(width: 5),
          Expanded(child: Text('${_walletName(tx.walletId)} • $title • $dateStr', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: wc))),
        ]),
        trailing: Text('$prefix${_money(tx.amount)}', style: L10n.numStyle(size: 13, color: tc)),
        onTap: () => _showTxSheet(existing: tx),
      ),
    );
  }

  Widget _buildTransactionsPage() {
    final filtered = _transactions.where((tx) {
      if (_filterType != 'all' && tx.type != _filterType) return false;
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        if (!tx.note.toLowerCase().contains(q) && !_categoryName(tx.categoryId).toLowerCase().contains(q) && !_walletName(tx.walletId).toLowerCase().contains(q)) return false;
      }
      return true;
    }).toList();

    return Column(children: [
      Padding(padding: const EdgeInsets.fromLTRB(16, 12, 16, 8), child: Column(children: [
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
      ])),
      Expanded(child: ListView.builder(padding: const EdgeInsets.fromLTRB(16, 0, 16, 40), itemCount: filtered.length, itemBuilder: (_, i) => _txTile(filtered[i]))),
    ]);
  }

  Future<void> _exportCsv() async {
    final buf = StringBuffer('Date,Type,Wallet,Category,Amount,AdminFee,Note\n');
    for (final tx in _transactions) {
      buf.writeln('${tx.date},${tx.type},"${_walletName(tx.walletId)}","${_categoryName(tx.categoryId)}",${tx.amount},${tx.adminFee},"${tx.note.replaceAll('"', '""')}"');
    }
    final dir = await getApplicationDocumentsDirectory();
    final file = File(p.join(dir.path, 'dompetme_export_${DateTime.now().millisecondsSinceEpoch}.csv'));
    await file.writeAsString(buf.toString());
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${t('csv_exported')}: ${file.path}')));
  }

  Future<void> _showTxSheet({String initialType = 'expense', TransactionItem? existing}) async {
    if (_wallets.isEmpty) return;
    String txType = existing?.type ?? initialType;
    String walletId = existing != null && _wallets.any((w) => w.id == existing.walletId) ? existing.walletId : _wallets.first.id;
    String? toWalletId = existing?.toWalletId ?? (_wallets.length > 1 ? _wallets[1].id : _wallets.first.id);
    String? pocketId = existing?.pocketId;
    String? categoryId = existing?.categoryId ?? _categories.where((c) => c.type == txType).firstOrNull?.id;
    final amountCtrl = TextEditingController(text: existing != null ? existing.amount.toStringAsFixed(0) : '');
    final adminCtrl = TextEditingController(text: (existing?.adminFee ?? 0).toStringAsFixed(0));
    final noteCtrl = TextEditingController(text: existing?.note ?? '');

    await showModalBottomSheet(context: context, isScrollControlled: true, builder: (ctx) => StatefulBuilder(builder: (ctx, setSheet) {
      final cats = _categories.where((c) => c.type == txType).toList();
      if (txType != 'transfer' && (categoryId == null || !cats.any((c) => c.id == categoryId))) categoryId = cats.firstOrNull?.id;
      final wp = _pockets.where((pk) => pk.walletId == walletId).toList();
      if (pocketId != null && !wp.any((pk) => pk.id == pocketId)) pocketId = null;
      if (!_wallets.any((w) => w.id == toWalletId)) toWalletId = _wallets.first.id;

      return Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, MediaQuery.of(ctx).viewInsets.bottom + 16),
        child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          if (existing != null) Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(t('edit_tx'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
          SegmentedButton<String>(segments: [ButtonSegment(value: 'expense', label: Text(t('out_short'))), ButtonSegment(value: 'income', label: Text(t('in_short'))), ButtonSegment(value: 'transfer', label: Text(t('transfer')))], selected: {txType}, onSelectionChanged: (s) => setSheet(() => txType = s.first)),
          const SizedBox(height: 12),
          TextField(controller: amountCtrl, keyboardType: TextInputType.number, autofocus: existing == null, style: L10n.numStyle(size: 16), decoration: InputDecoration(labelText: '${t('amount')} ($_cur)')),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(initialValue: walletId, decoration: InputDecoration(labelText: txType == 'transfer' ? t('from_wallet') : t('wallet')), items: _wallets.map((w) => DropdownMenuItem(value: w.id, child: Row(children: [CircleAvatar(radius: 5, backgroundColor: Color(w.colorValue)), const SizedBox(width: 8), Text(L10n.translateWallet(widget.lang, w.name))]))).toList(), onChanged: (v) => setSheet(() => walletId = v!)),
          if (wp.isNotEmpty && txType != 'transfer') ...[
            const SizedBox(height: 10),
            DropdownButtonFormField<String?>(initialValue: pocketId, decoration: InputDecoration(labelText: t('pocket_opt')), items: [DropdownMenuItem<String?>(value: null, child: Text(t('no_pocket'))), ...wp.map((pk) => DropdownMenuItem<String?>(value: pk.id, child: Text(L10n.translatePocket(widget.lang, pk.name))))], onChanged: (v) => setSheet(() => pocketId = v)),
          ],
          const SizedBox(height: 10),
          if (txType == 'transfer') ...[
            DropdownButtonFormField<String>(initialValue: toWalletId, decoration: InputDecoration(labelText: t('to_wallet')), items: _wallets.map((w) => DropdownMenuItem(value: w.id, child: Row(children: [CircleAvatar(radius: 5, backgroundColor: Color(w.colorValue)), const SizedBox(width: 8), Text(L10n.translateWallet(widget.lang, w.name))]))).toList(), onChanged: (v) => setSheet(() => toWalletId = v)),
            const SizedBox(height: 10),
            TextField(controller: adminCtrl, keyboardType: TextInputType.number, style: L10n.numStyle(), decoration: InputDecoration(labelText: t('admin_fee'))),
          ] else
            DropdownButtonFormField<String>(initialValue: categoryId, decoration: InputDecoration(labelText: t('category')), items: cats.map((c) => DropdownMenuItem(value: c.id, child: Text(L10n.translateCategory(widget.lang, c.name)))).toList(), onChanged: (v) => setSheet(() => categoryId = v)),
          const SizedBox(height: 10),
          TextField(controller: noteCtrl, decoration: InputDecoration(labelText: t('note'))),
          const SizedBox(height: 14),
          Row(children: [
            if (existing != null) ...[
              OutlinedButton.icon(onPressed: () async { await DbHelper.instance.softDelete('transactions', existing.id); if (ctx.mounted) Navigator.pop(ctx); _reloadData(); }, icon: const Icon(Icons.delete_outline, color: Colors.red), label: Text(t('delete'), style: const TextStyle(color: Colors.red))),
              const SizedBox(width: 8),
            ],
            Expanded(child: FilledButton(onPressed: () async {
              final amt = double.tryParse(amountCtrl.text) ?? 0;
              if (amt <= 0) return;
              final now = DateTime.now().toUtc().toIso8601String();
              await DbHelper.instance.upsertTransaction(TransactionItem(id: existing?.id ?? _uuid.v4(), walletId: walletId, toWalletId: txType == 'transfer' ? toWalletId : null, pocketId: txType == 'transfer' ? null : pocketId, categoryId: txType == 'transfer' ? null : categoryId, type: txType, amount: amt, adminFee: txType == 'transfer' ? (double.tryParse(adminCtrl.text) ?? 0) : 0, note: noteCtrl.text.trim(), date: existing?.date ?? now, updatedAt: now));
              if (ctx.mounted) Navigator.pop(ctx);
              _reloadData();
            }, child: Text(existing == null ? t('save_tx') : t('save')))),
          ]),
        ])),
      );
    }));
  }
}
