import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../database/db_helper.dart';
import '../models/finance_models.dart';
import '../utils/app_strings.dart';

class AssetsPage extends StatefulWidget {
  final String lang;
  final List<Wallet> wallets;
  final List<Pocket> pockets;
  final List<CategoryItem> categories;
  final List<TransactionItem> transactions;
  final List<SavingsGoal> goals;
  final List<DebtItem> debts;
  final List<GoldHolding> gold;
  final List<RecurringRule> recurring;
  final String Function(double) money;
  final Future<void> Function() onReload;

  const AssetsPage({
    super.key, required this.lang, required this.wallets, required this.pockets,
    required this.categories, required this.transactions, required this.goals,
    required this.debts, required this.gold, required this.recurring,
    required this.money, required this.onReload,
  });

  @override
  State<AssetsPage> createState() => _AssetsPageState();
}

class _AssetsPageState extends State<AssetsPage> {
  static const _uuid = Uuid();
  int _section = 0;

  String t(String k) => L10n.t(widget.lang, k);
  String get _cur => L10n.currencySymbol(widget.lang).trim();
  Wallet? _wallet(String id) => widget.wallets.where((w) => w.id == id).firstOrNull;
  String _wName(String id) { final n = _wallet(id)?.name; return n == null ? '-' : L10n.translateWallet(widget.lang, n); }

  @override
  Widget build(BuildContext context) {
    final tabs = [t('tab_budget'), t('tab_pocket'), t('tab_goal'), t('tab_gold'), t('tab_debt'), t('tab_recurring')];
    return Column(children: [
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
        child: Row(children: List.generate(tabs.length, (i) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: ChoiceChip(label: Text(tabs[i]), selected: _section == i, onSelected: (_) => setState(() => _section = i)),
        ))),
      ),
      Expanded(child: ListView(padding: const EdgeInsets.fromLTRB(16, 4, 16, 40), children: _buildSection())),
    ]);
  }

  List<Widget> _buildSection() => switch (_section) {
    0 => _buildBudgets(),
    1 => _buildPockets(),
    2 => _buildGoals(),
    3 => _buildGold(),
    4 => _buildDebts(),
    _ => _buildRecurring(),
  };

  Widget _topAction(String title, VoidCallback onAdd) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
      FilledButton.tonalIcon(onPressed: onAdd, icon: const Icon(Icons.add, size: 18), label: Text(t('add'))),
    ]),
  );

  List<Widget> _buildBudgets() {
    final now = DateTime.now();
    final cats = widget.categories.where((c) => c.type == 'expense').toList();
    double spentFor(String id) => widget.transactions.where((tx) {
      final dt = DateTime.parse(tx.date).toLocal();
      return tx.type == 'expense' && tx.categoryId == id && dt.year == now.year && dt.month == now.month;
    }).fold(0.0, (s, tx) => s + tx.amount);

    return [
      Padding(padding: const EdgeInsets.only(bottom: 10), child: Text(t('budget_month'), style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600))),
      ...cats.map((c) {
        final sp = spentFor(c.id), lim = c.budgetLimit, ratio = lim > 0 ? (sp / lim).clamp(0.0, 1.0) : 0.0;
        final col = lim <= 0 ? Colors.grey : (sp > lim ? Colors.red : (ratio >= 0.8 ? Colors.orange : Colors.teal));
        return Card(child: ListTile(
          title: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(L10n.translateCategory(widget.lang, c.name), style: const TextStyle(fontWeight: FontWeight.w600)),
            Text(lim <= 0 ? t('unlimited') : (sp > lim ? t('over_limit') : '${(ratio * 100).toStringAsFixed(0)}%'), style: L10n.numStyle(size: 12, color: col)),
          ]),
          subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const SizedBox(height: 6),
            if (lim > 0) LinearProgressIndicator(value: ratio, color: col, minHeight: 6, borderRadius: BorderRadius.circular(4)),
            const SizedBox(height: 4),
            Text(lim > 0 ? '${widget.money(sp)} / ${widget.money(lim)}' : widget.money(sp), style: L10n.numStyle(size: 12, weight: FontWeight.w500)),
          ]),
          trailing: const Icon(Icons.edit_outlined, size: 18),
          onTap: () => _editBudget(c),
        ));
      }),
    ];
  }

  List<Widget> _buildPockets() => [
    _topAction(t('tab_pocket'), () => _pocketDialog()),
    if (widget.pockets.isEmpty) _empty(t('empty_pocket')),
    ...widget.pockets.map((pk) {
      final wc = Color(_wallet(pk.walletId)?.colorValue ?? 0xFF0F766E);
      return Card(child: ListTile(
        leading: CircleAvatar(backgroundColor: wc.withValues(alpha: 0.14), child: Icon(Icons.wallet_rounded, color: wc, size: 18)),
        title: Text(L10n.translatePocket(widget.lang, pk.name), style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('${_wName(pk.walletId)} • ${widget.money(pk.monthlyBudget)}', style: TextStyle(color: wc, fontSize: 12)),
        trailing: Text('${t('remaining')} ${widget.money(pk.currentBalance)}', style: L10n.numStyle(size: 12, color: pk.currentBalance <= pk.lowThreshold ? Colors.red : Colors.teal)),
        onTap: () => _pocketDialog(existing: pk),
      ));
    }),
  ];

  List<Widget> _buildGoals() => [
    _topAction(t('tab_goal'), () => _goalDialog()),
    if (widget.goals.isEmpty) _empty(t('empty_goal')),
    ...widget.goals.map((g) {
      final ratio = g.targetAmount > 0 ? (g.savedAmount / g.targetAmount).clamp(0.0, 1.0) : 0.0;
      return Card(child: ListTile(
        title: Text(g.name, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const SizedBox(height: 6),
          LinearProgressIndicator(value: ratio, minHeight: 6, borderRadius: BorderRadius.circular(4)),
          const SizedBox(height: 4),
          Text('${widget.money(g.savedAmount)} / ${widget.money(g.targetAmount)} (${(ratio * 100).toStringAsFixed(0)}%)', style: L10n.numStyle(size: 12, weight: FontWeight.w500)),
        ]),
        trailing: IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: () => _addGoalProgress(g)),
        onTap: () => _goalDialog(existing: g),
      ));
    }),
  ];

  List<Widget> _buildGold() => [
    _topAction(t('tab_gold'), () => _goldDialog()),
    if (widget.gold.isEmpty) _empty(t('empty_gold')),
    ...widget.gold.map((au) {
      final profit = au.unrealizedProfit;
      return Card(child: ListTile(
        leading: const CircleAvatar(backgroundColor: Color(0xFFFEF3C7), child: Icon(Icons.workspace_premium, color: Color(0xFFD97706))),
        title: Text('${au.label} • ${au.grams} gr', style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('${widget.money(au.currentValue)} (${widget.money(au.currentPricePerGram)}/gr)', style: L10n.numStyle(size: 11, weight: FontWeight.w500)),
        trailing: Text('${profit >= 0 ? '+' : ''}${widget.money(profit)}', style: L10n.numStyle(size: 12, color: profit >= 0 ? Colors.green : Colors.red)),
        onTap: () => _goldDialog(existing: au),
      ));
    }),
  ];

  List<Widget> _buildDebts() => [
    _topAction(t('tab_debt'), () => _debtDialog()),
    if (widget.debts.isEmpty) _empty(t('empty_debt')),
    ...widget.debts.map((d) {
      final isDebt = d.kind == 'debt';
      return Card(child: ListTile(
        title: Text('${isDebt ? t('debt') : t('receivable')}: ${d.personOrName}', style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('${t('remaining')} ${widget.money(d.remaining)} / ${widget.money(d.totalAmount)}', style: L10n.numStyle(size: 11, weight: FontWeight.w500)),
        trailing: d.remaining > 0 ? FilledButton.tonal(onPressed: () => _payDebt(d), child: Text(t('pay'))) : Chip(label: Text(t('paid_off'))),
        onTap: () => _debtDialog(existing: d),
      ));
    }),
  ];

  List<Widget> _buildRecurring() => [
    _topAction(t('tab_recurring'), () => _recurringDialog()),
    if (widget.recurring.isEmpty) _empty(t('empty_rec')),
    ...widget.recurring.map((r) {
      final wc = Color(_wallet(r.walletId)?.colorValue ?? 0xFF0F766E);
      return Card(child: ListTile(
        leading: CircleAvatar(backgroundColor: wc.withValues(alpha: 0.14), child: Icon(Icons.repeat, color: wc, size: 18)),
        title: Text(r.title, style: const TextStyle(fontWeight: FontWeight.w600)),
        subtitle: Text('${_wName(r.walletId)} • ${widget.money(r.amount)} / ${r.intervalDays}${t('days_short')} • ${r.nextDueDate.substring(0, 10)}', style: L10n.numStyle(size: 11, weight: FontWeight.w500)),
        trailing: const Icon(Icons.edit_outlined, size: 18),
        onTap: () => _recurringDialog(existing: r),
      ));
    }),
  ];

  Widget _empty(String msg) => Card(child: Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(msg))));

  Future<void> _editBudget(CategoryItem c) async {
    final ctrl = TextEditingController(text: c.budgetLimit.toStringAsFixed(0));
    await showDialog(context: context, builder: (ctx) => AlertDialog(
      title: Text(L10n.translateCategory(widget.lang, c.name)),
      content: TextField(controller: ctrl, keyboardType: TextInputType.number, style: L10n.numStyle(), decoration: InputDecoration(labelText: '${t('amount')} ($_cur)')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('cancel'))),
        FilledButton(onPressed: () async { await DbHelper.instance.upsertCategory(CategoryItem(id: c.id, name: c.name, type: c.type, budgetLimit: double.tryParse(ctrl.text) ?? 0, updatedAt: DateTime.now().toUtc().toIso8601String())); if (ctx.mounted) Navigator.pop(ctx); widget.onReload(); }, child: Text(t('save'))),
      ],
    ));
  }

  Future<void> _pocketDialog({Pocket? existing}) async {
    if (widget.wallets.isEmpty) return;
    final nCtrl = TextEditingController(text: existing?.name ?? '');
    final bCtrl = TextEditingController(text: (existing?.monthlyBudget ?? 500000).toStringAsFixed(0));
    final lCtrl = TextEditingController(text: (existing?.lowThreshold ?? 50000).toStringAsFixed(0));
    String wId = existing != null && widget.wallets.any((w) => w.id == existing.walletId) ? existing.walletId : widget.wallets.first.id;
    await showDialog(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setD) => AlertDialog(
      title: Text(existing == null ? t('tab_pocket') : '${t('edit')} ${t('tab_pocket')}'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        DropdownButtonFormField<String>(initialValue: wId, items: widget.wallets.map((w) => DropdownMenuItem(value: w.id, child: Row(children: [CircleAvatar(radius: 5, backgroundColor: Color(w.colorValue)), const SizedBox(width: 8), Text(L10n.translateWallet(widget.lang, w.name))]))).toList(), onChanged: (v) => setD(() => wId = v!), decoration: InputDecoration(labelText: t('wallet'))),
        const SizedBox(height: 8),
        TextField(controller: nCtrl, decoration: InputDecoration(labelText: t('note'))),
        const SizedBox(height: 8),
        TextField(controller: bCtrl, keyboardType: TextInputType.number, style: L10n.numStyle(), decoration: InputDecoration(labelText: '${t('amount')} ($_cur)')),
        const SizedBox(height: 8),
        TextField(controller: lCtrl, keyboardType: TextInputType.number, style: L10n.numStyle(), decoration: InputDecoration(labelText: '${t('low_pockets')} ($_cur)')),
      ])),
      actions: [
        if (existing != null) TextButton(onPressed: () async { await DbHelper.instance.softDelete('pockets', existing.id); if (ctx.mounted) Navigator.pop(ctx); widget.onReload(); }, child: Text(t('delete'), style: const TextStyle(color: Colors.red))),
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('cancel'))),
        FilledButton(onPressed: () async { if (nCtrl.text.trim().isEmpty) return; await DbHelper.instance.upsertPocket(Pocket(id: existing?.id ?? _uuid.v4(), walletId: wId, name: nCtrl.text.trim(), monthlyBudget: double.tryParse(bCtrl.text) ?? 0, lowThreshold: double.tryParse(lCtrl.text) ?? 50000, updatedAt: DateTime.now().toUtc().toIso8601String())); if (ctx.mounted) Navigator.pop(ctx); widget.onReload(); }, child: Text(t('save'))),
      ],
    )));
  }

  Future<void> _goalDialog({SavingsGoal? existing}) async {
    final nCtrl = TextEditingController(text: existing?.name ?? '');
    final tCtrl = TextEditingController(text: existing != null ? existing.targetAmount.toStringAsFixed(0) : '');
    final sCtrl = TextEditingController(text: (existing?.savedAmount ?? 0).toStringAsFixed(0));
    await showDialog(context: context, builder: (ctx) => AlertDialog(
      title: Text(existing == null ? t('tab_goal') : '${t('edit')} ${t('tab_goal')}'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: nCtrl, decoration: InputDecoration(labelText: t('note'))),
        const SizedBox(height: 8),
        TextField(controller: tCtrl, keyboardType: TextInputType.number, style: L10n.numStyle(), decoration: InputDecoration(labelText: '${t('amount')} ($_cur)')),
        if (existing != null) ...[const SizedBox(height: 8), TextField(controller: sCtrl, keyboardType: TextInputType.number, style: L10n.numStyle(), decoration: InputDecoration(labelText: '${t('save')} ($_cur)'))],
      ]),
      actions: [
        if (existing != null) TextButton(onPressed: () async { await DbHelper.instance.softDelete('goals', existing.id); if (ctx.mounted) Navigator.pop(ctx); widget.onReload(); }, child: Text(t('delete'), style: const TextStyle(color: Colors.red))),
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('cancel'))),
        FilledButton(onPressed: () async { final tgt = double.tryParse(tCtrl.text) ?? 0; if (nCtrl.text.trim().isEmpty || tgt <= 0) return; await DbHelper.instance.upsertGoal(SavingsGoal(id: existing?.id ?? _uuid.v4(), name: nCtrl.text.trim(), targetAmount: tgt, savedAmount: double.tryParse(sCtrl.text) ?? 0, deadline: existing?.deadline ?? '', updatedAt: DateTime.now().toUtc().toIso8601String())); if (ctx.mounted) Navigator.pop(ctx); widget.onReload(); }, child: Text(t('save'))),
      ],
    ));
  }

  Future<void> _addGoalProgress(SavingsGoal g) async {
    final ctrl = TextEditingController();
    await showDialog(context: context, builder: (ctx) => AlertDialog(
      title: Text(g.name),
      content: TextField(controller: ctrl, keyboardType: TextInputType.number, style: L10n.numStyle(), decoration: InputDecoration(labelText: '${t('amount')} ($_cur)')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('cancel'))),
        FilledButton(onPressed: () async { final a = double.tryParse(ctrl.text) ?? 0; if (a <= 0) return; await DbHelper.instance.upsertGoal(SavingsGoal(id: g.id, name: g.name, targetAmount: g.targetAmount, savedAmount: g.savedAmount + a, deadline: g.deadline, updatedAt: DateTime.now().toUtc().toIso8601String())); if (ctx.mounted) Navigator.pop(ctx); widget.onReload(); }, child: Text(t('add'))),
      ],
    ));
  }

  Future<void> _goldDialog({GoldHolding? existing}) async {
    final lCtrl = TextEditingController(text: existing?.label ?? 'Antam');
    final gCtrl = TextEditingController(text: '${existing?.grams ?? 1}');
    final bCtrl = TextEditingController(text: (existing?.buyPricePerGram ?? 1500000).toStringAsFixed(0));
    final cCtrl = TextEditingController(text: (existing?.currentPricePerGram ?? 1550000).toStringAsFixed(0));
    await showDialog(context: context, builder: (ctx) => AlertDialog(
      title: Text(existing == null ? t('tab_gold') : '${t('edit')} ${t('tab_gold')}'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: lCtrl, decoration: InputDecoration(labelText: t('note'))),
        const SizedBox(height: 8),
        TextField(controller: gCtrl, keyboardType: TextInputType.number, style: L10n.numStyle(), decoration: const InputDecoration(labelText: 'gram')),
        const SizedBox(height: 8),
        TextField(controller: bCtrl, keyboardType: TextInputType.number, style: L10n.numStyle(), decoration: InputDecoration(labelText: t('buy_price'))),
        const SizedBox(height: 8),
        TextField(controller: cCtrl, keyboardType: TextInputType.number, style: L10n.numStyle(), decoration: InputDecoration(labelText: t('now_price'))),
      ])),
      actions: [
        if (existing != null) TextButton(onPressed: () async { await DbHelper.instance.softDelete('gold_holdings', existing.id); if (ctx.mounted) Navigator.pop(ctx); widget.onReload(); }, child: Text(t('delete'), style: const TextStyle(color: Colors.red))),
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('cancel'))),
        FilledButton(onPressed: () async { await DbHelper.instance.upsertGold(GoldHolding(id: existing?.id ?? _uuid.v4(), label: lCtrl.text.trim(), grams: double.tryParse(gCtrl.text) ?? 0, buyPricePerGram: double.tryParse(bCtrl.text) ?? 0, currentPricePerGram: double.tryParse(cCtrl.text) ?? 0, updatedAt: DateTime.now().toUtc().toIso8601String())); if (ctx.mounted) Navigator.pop(ctx); widget.onReload(); }, child: Text(t('save'))),
      ],
    ));
  }

  Future<void> _debtDialog({DebtItem? existing}) async {
    final nCtrl = TextEditingController(text: existing?.personOrName ?? '');
    final aCtrl = TextEditingController(text: existing != null ? existing.totalAmount.toStringAsFixed(0) : '');
    final pCtrl = TextEditingController(text: (existing?.paidAmount ?? 0).toStringAsFixed(0));
    String kind = existing?.kind ?? 'debt';
    await showDialog(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setD) => AlertDialog(
      title: Text(existing == null ? t('tab_debt') : '${t('edit')} ${t('tab_debt')}'),
      content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
        SegmentedButton<String>(segments: [ButtonSegment(value: 'debt', label: Text(t('debt'))), ButtonSegment(value: 'receivable', label: Text(t('receivable')))], selected: {kind}, onSelectionChanged: (s) => setD(() => kind = s.first)),
        const SizedBox(height: 8),
        TextField(controller: nCtrl, decoration: InputDecoration(labelText: t('note'))),
        const SizedBox(height: 8),
        TextField(controller: aCtrl, keyboardType: TextInputType.number, style: L10n.numStyle(), decoration: InputDecoration(labelText: '${t('amount')} ($_cur)')),
        if (existing != null) ...[const SizedBox(height: 8), TextField(controller: pCtrl, keyboardType: TextInputType.number, style: L10n.numStyle(), decoration: InputDecoration(labelText: '${t('paid_off')} ($_cur)'))],
      ])),
      actions: [
        if (existing != null) TextButton(onPressed: () async { await DbHelper.instance.softDelete('debts', existing.id); if (ctx.mounted) Navigator.pop(ctx); widget.onReload(); }, child: Text(t('delete'), style: const TextStyle(color: Colors.red))),
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('cancel'))),
        FilledButton(onPressed: () async { final a = double.tryParse(aCtrl.text) ?? 0; if (nCtrl.text.trim().isEmpty || a <= 0) return; await DbHelper.instance.upsertDebt(DebtItem(id: existing?.id ?? _uuid.v4(), personOrName: nCtrl.text.trim(), kind: kind, totalAmount: a, paidAmount: double.tryParse(pCtrl.text) ?? 0, dueDate: existing?.dueDate ?? '', note: existing?.note ?? '', updatedAt: DateTime.now().toUtc().toIso8601String())); if (ctx.mounted) Navigator.pop(ctx); widget.onReload(); }, child: Text(t('save'))),
      ],
    )));
  }

  Future<void> _payDebt(DebtItem d) async {
    final ctrl = TextEditingController(text: d.remaining.toStringAsFixed(0));
    await showDialog(context: context, builder: (ctx) => AlertDialog(
      title: Text(d.personOrName),
      content: TextField(controller: ctrl, keyboardType: TextInputType.number, style: L10n.numStyle(), decoration: InputDecoration(labelText: '${t('amount')} ($_cur)')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('cancel'))),
        FilledButton(onPressed: () async { final p = double.tryParse(ctrl.text) ?? 0; if (p <= 0) return; await DbHelper.instance.upsertDebt(DebtItem(id: d.id, personOrName: d.personOrName, kind: d.kind, totalAmount: d.totalAmount, paidAmount: d.paidAmount + p, dueDate: d.dueDate, note: d.note, updatedAt: DateTime.now().toUtc().toIso8601String())); if (ctx.mounted) Navigator.pop(ctx); widget.onReload(); }, child: Text(t('save'))),
      ],
    ));
  }

  Future<void> _recurringDialog({RecurringRule? existing}) async {
    if (widget.wallets.isEmpty) return;
    final tCtrl = TextEditingController(text: existing?.title ?? '');
    final aCtrl = TextEditingController(text: existing != null ? existing.amount.toStringAsFixed(0) : '');
    final dCtrl = TextEditingController(text: '${existing?.intervalDays ?? 30}');
    String type = existing?.type ?? 'expense';
    String wId = existing != null && widget.wallets.any((w) => w.id == existing.walletId) ? existing.walletId : widget.wallets.first.id;
    String? catId = existing?.categoryId ?? widget.categories.where((c) => c.type == type).firstOrNull?.id;
    await showDialog(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setD) {
      final cats = widget.categories.where((c) => c.type == type).toList();
      if (catId == null || !cats.any((c) => c.id == catId)) catId = cats.firstOrNull?.id;
      return AlertDialog(
        title: Text(existing == null ? t('tab_recurring') : '${t('edit')} ${t('tab_recurring')}'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          SegmentedButton<String>(segments: [ButtonSegment(value: 'expense', label: Text(t('out_short'))), ButtonSegment(value: 'income', label: Text(t('in_short')))], selected: {type}, onSelectionChanged: (s) => setD(() { type = s.first; catId = widget.categories.where((c) => c.type == type).firstOrNull?.id; })),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(initialValue: wId, items: widget.wallets.map((w) => DropdownMenuItem(value: w.id, child: Row(children: [CircleAvatar(radius: 5, backgroundColor: Color(w.colorValue)), const SizedBox(width: 8), Text(L10n.translateWallet(widget.lang, w.name))]))).toList(), onChanged: (v) => setD(() => wId = v!), decoration: InputDecoration(labelText: t('wallet'))),
          const SizedBox(height: 8),
          TextField(controller: tCtrl, decoration: InputDecoration(labelText: t('note'))),
          const SizedBox(height: 8),
          TextField(controller: aCtrl, keyboardType: TextInputType.number, style: L10n.numStyle(), decoration: InputDecoration(labelText: '${t('amount')} ($_cur)')),
          const SizedBox(height: 8),
          TextField(controller: dCtrl, keyboardType: TextInputType.number, style: L10n.numStyle(), decoration: InputDecoration(labelText: t('days_label'))),
        ])),
        actions: [
          if (existing != null) TextButton(onPressed: () async { await DbHelper.instance.softDelete('recurring_rules', existing.id); if (ctx.mounted) Navigator.pop(ctx); widget.onReload(); }, child: Text(t('delete'), style: const TextStyle(color: Colors.red))),
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('cancel'))),
          FilledButton(onPressed: () async { final a = double.tryParse(aCtrl.text) ?? 0; if (tCtrl.text.trim().isEmpty || a <= 0) return; final days = int.tryParse(dCtrl.text) ?? 30; await DbHelper.instance.upsertRecurring(RecurringRule(id: existing?.id ?? _uuid.v4(), title: tCtrl.text.trim(), type: type, walletId: wId, categoryId: catId, amount: a, intervalDays: days, nextDueDate: existing?.nextDueDate ?? DateTime.now().toUtc().add(Duration(days: days)).toIso8601String(), updatedAt: DateTime.now().toUtc().toIso8601String())); if (ctx.mounted) Navigator.pop(ctx); widget.onReload(); }, child: Text(t('save'))),
        ],
      );
    }));
  }
}
