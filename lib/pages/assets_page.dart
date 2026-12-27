import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../database/db_helper.dart';
import '../models/finance_models.dart';

class AssetsPage extends StatefulWidget {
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
    super.key,
    required this.wallets,
    required this.pockets,
    required this.categories,
    required this.transactions,
    required this.goals,
    required this.debts,
    required this.gold,
    required this.recurring,
    required this.money,
    required this.onReload,
  });

  @override
  State<AssetsPage> createState() => _AssetsPageState();
}

class _AssetsPageState extends State<AssetsPage> {
  static const _uuid = Uuid();
  int _section = 0;
  final _tabs = const ['Anggaran', 'Kantong', 'Target', 'Emas', 'Utang', 'Rutin'];

  String _walletName(String id) =>
      widget.wallets.where((w) => w.id == id).firstOrNull?.name ?? '-';

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: Row(
            children: List.generate(_tabs.length, (i) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(_tabs[i]),
                  selected: _section == i,
                  onSelected: (_) => setState(() => _section = i),
                ),
              );
            }),
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
            children: _buildSection(),
          ),
        ),
      ],
    );
  }

  List<Widget> _buildSection() {
    switch (_section) {
      case 0:
        return _buildBudgets();
      case 1:
        return _buildPockets();
      case 2:
        return _buildGoals();
      case 3:
        return _buildGold();
      case 4:
        return _buildDebts();
      default:
        return _buildRecurring();
    }
  }

  Widget _topAction(String title, VoidCallback onAdd) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
            FilledButton.tonalIcon(onPressed: onAdd, icon: const Icon(Icons.add, size: 18), label: const Text('Tambah')),
          ],
        ),
      );

  List<Widget> _buildBudgets() {
    final now = DateTime.now();
    final expenseCats = widget.categories.where((c) => c.type == 'expense').toList();
    double spentFor(String catId) => widget.transactions.where((t) {
          final dt = DateTime.parse(t.date).toLocal();
          return t.type == 'expense' && t.categoryId == catId && dt.year == now.year && dt.month == now.month;
        }).fold(0.0, (s, t) => s + t.amount);

    return [
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text('Anggaran Bulan Ini', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
      ),
      ...expenseCats.map((c) {
        final spent = spentFor(c.id), limit = c.budgetLimit;
        final ratio = limit > 0 ? (spent / limit).clamp(0.0, 1.0) : 0.0;
        final color = limit <= 0 ? Colors.grey : (spent > limit ? Colors.red : (ratio >= 0.8 ? Colors.orange : Colors.teal));
        return Card(
          child: ListTile(
            title: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(c.name, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(limit <= 0 ? 'Bebas' : (spent > limit ? 'Melebihi!' : '${(ratio * 100).toStringAsFixed(0)}%'),
                  style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
            ]),
            subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              const SizedBox(height: 6),
              if (limit > 0) LinearProgressIndicator(value: ratio, color: color, minHeight: 6, borderRadius: BorderRadius.circular(4)),
              const SizedBox(height: 4),
              Text(limit > 0 ? '${widget.money(spent)} / ${widget.money(limit)}' : widget.money(spent)),
            ]),
            trailing: IconButton(icon: const Icon(Icons.tune, size: 18), onPressed: () => _editBudget(c)),
          ),
        );
      }),
    ];
  }

  List<Widget> _buildPockets() => [
        _topAction('Kantong Dompet', _addPocket),
        if (widget.pockets.isEmpty) _empty('Belum ada kantong anggaran.'),
        ...widget.pockets.map((pk) => Card(
              child: ListTile(
                title: Text(pk.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('${_walletName(pk.walletId)} • Jatah ${widget.money(pk.monthlyBudget)}'),
                trailing: Text('Sisa ${widget.money(pk.currentBalance)}',
                    style: TextStyle(fontWeight: FontWeight.bold, color: pk.currentBalance <= pk.lowThreshold ? Colors.red : Colors.teal)),
              ),
            )),
      ];

  List<Widget> _buildGoals() => [
        _topAction('Target Tabungan', _addGoal),
        if (widget.goals.isEmpty) _empty('Belum ada target tabungan.'),
        ...widget.goals.map((g) {
          final ratio = g.targetAmount > 0 ? (g.savedAmount / g.targetAmount).clamp(0.0, 1.0) : 0.0;
          return Card(
            child: ListTile(
              title: Text(g.name, style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const SizedBox(height: 6),
                LinearProgressIndicator(value: ratio, minHeight: 6, borderRadius: BorderRadius.circular(4)),
                const SizedBox(height: 4),
                Text('${widget.money(g.savedAmount)} / ${widget.money(g.targetAmount)} (${(ratio * 100).toStringAsFixed(0)}%)'),
              ]),
              trailing: IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: () => _addGoalProgress(g)),
            ),
          );
        }),
      ];

  List<Widget> _buildGold() => [
        _topAction('Tabungan Emas', _addGold),
        if (widget.gold.isEmpty) _empty('Belum ada catatan emas.'),
        ...widget.gold.map((au) {
          final profit = au.unrealizedProfit;
          return Card(
            child: ListTile(
              leading: const CircleAvatar(backgroundColor: Color(0xFFFEF3C7), child: Icon(Icons.workspace_premium, color: Color(0xFFD97706))),
              title: Text('${au.label} • ${au.grams} gr', style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('${widget.money(au.currentValue)} (${widget.money(au.currentPricePerGram)}/gr)'),
              trailing: Text('${profit >= 0 ? '+' : ''}${widget.money(profit)}',
                  style: TextStyle(fontWeight: FontWeight.bold, color: profit >= 0 ? Colors.green : Colors.red)),
              onTap: () => _updateGold(au),
            ),
          );
        }),
      ];

  List<Widget> _buildDebts() => [
        _topAction('Utang & Piutang', _addDebt),
        if (widget.debts.isEmpty) _empty('Tidak ada catatan utang atau piutang.'),
        ...widget.debts.map((d) {
          final isDebt = d.kind == 'debt';
          return Card(
            child: ListTile(
              title: Text('${isDebt ? "Utang" : "Piutang"}: ${d.personOrName}', style: const TextStyle(fontWeight: FontWeight.w600)),
              subtitle: Text('Sisa ${widget.money(d.remaining)} dari ${widget.money(d.totalAmount)}'),
              trailing: d.remaining > 0 ? FilledButton.tonal(onPressed: () => _payDebt(d), child: const Text('Bayar')) : const Chip(label: Text('Lunas')),
            ),
          );
        }),
      ];

  List<Widget> _buildRecurring() => [
        _topAction('Transaksi Berulang', _addRecurring),
        if (widget.recurring.isEmpty) _empty('Belum ada jadwal rutin.'),
        ...widget.recurring.map((r) => Card(
              child: ListTile(
                title: Text(r.title, style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text('${widget.money(r.amount)} / ${r.intervalDays} hari • Next: ${r.nextDueDate.substring(0, 10)}'),
                trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () async { await DbHelper.instance.softDelete('recurring_rules', r.id); widget.onReload(); }),
              ),
            )),
      ];

  Widget _empty(String msg) => Card(child: Padding(padding: const EdgeInsets.all(24), child: Center(child: Text(msg))));

  Future<void> _editBudget(CategoryItem c) async {
    final ctrl = TextEditingController(text: c.budgetLimit.toStringAsFixed(0));
    await showDialog(context: context, builder: (ctx) => AlertDialog(
      title: Text('Batas ${c.name}'),
      content: TextField(controller: ctrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Batas Bulanan (Rp)')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
        FilledButton(onPressed: () async { await DbHelper.instance.upsertCategory(CategoryItem(id: c.id, name: c.name, type: c.type, budgetLimit: double.tryParse(ctrl.text) ?? 0, updatedAt: DateTime.now().toUtc().toIso8601String())); if (ctx.mounted) Navigator.pop(ctx); widget.onReload(); }, child: const Text('Simpan')),
      ],
    ));
  }

  Future<void> _addPocket() async {
    if (widget.wallets.isEmpty) return;
    final nCtrl = TextEditingController(), bCtrl = TextEditingController(text: '500000');
    String wId = widget.wallets.first.id;
    await showDialog(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setD) => AlertDialog(
      title: const Text('Tambah Kantong'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        DropdownButtonFormField<String>(initialValue: wId, items: widget.wallets.map((w) => DropdownMenuItem(value: w.id, child: Text(w.name))).toList(), onChanged: (v) => setD(() => wId = v!), decoration: const InputDecoration(labelText: 'Dompet Induk')),
        const SizedBox(height: 8),
        TextField(controller: nCtrl, decoration: const InputDecoration(labelText: 'Nama Kantong')),
        const SizedBox(height: 8),
        TextField(controller: bCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Alokasi Bulanan')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
        FilledButton(onPressed: () async { if (nCtrl.text.trim().isEmpty) return; await DbHelper.instance.upsertPocket(Pocket(id: _uuid.v4(), walletId: wId, name: nCtrl.text.trim(), monthlyBudget: double.tryParse(bCtrl.text) ?? 0, updatedAt: DateTime.now().toUtc().toIso8601String())); if (ctx.mounted) Navigator.pop(ctx); widget.onReload(); }, child: const Text('Simpan')),
      ],
    )));
  }

  Future<void> _addGoal() async {
    final nCtrl = TextEditingController(), tCtrl = TextEditingController();
    await showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Tambah Target Tabungan'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: nCtrl, decoration: const InputDecoration(labelText: 'Nama Target')),
        const SizedBox(height: 8),
        TextField(controller: tCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Target Nominal (Rp)')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
        FilledButton(onPressed: () async { final t = double.tryParse(tCtrl.text) ?? 0; if (nCtrl.text.trim().isEmpty || t <= 0) return; await DbHelper.instance.upsertGoal(SavingsGoal(id: _uuid.v4(), name: nCtrl.text.trim(), targetAmount: t, deadline: '', updatedAt: DateTime.now().toUtc().toIso8601String())); if (ctx.mounted) Navigator.pop(ctx); widget.onReload(); }, child: const Text('Simpan')),
      ],
    ));
  }

  Future<void> _addGoalProgress(SavingsGoal g) async {
    final ctrl = TextEditingController();
    await showDialog(context: context, builder: (ctx) => AlertDialog(
      title: Text('Setor: ${g.name}'),
      content: TextField(controller: ctrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Nominal Setoran (Rp)')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
        FilledButton(onPressed: () async { final a = double.tryParse(ctrl.text) ?? 0; if (a <= 0) return; await DbHelper.instance.upsertGoal(SavingsGoal(id: g.id, name: g.name, targetAmount: g.targetAmount, savedAmount: g.savedAmount + a, deadline: g.deadline, updatedAt: DateTime.now().toUtc().toIso8601String())); if (ctx.mounted) Navigator.pop(ctx); widget.onReload(); }, child: const Text('Tambah')),
      ],
    ));
  }

  Future<void> _addGold() async {
    final lCtrl = TextEditingController(text: 'Emas Antam'), gCtrl = TextEditingController(text: '1'), bCtrl = TextEditingController(text: '1500000'), cCtrl = TextEditingController(text: '1550000');
    await showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Tambah Aset Emas'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: lCtrl, decoration: const InputDecoration(labelText: 'Label')),
        const SizedBox(height: 8),
        TextField(controller: gCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Berat (gram)')),
        const SizedBox(height: 8),
        TextField(controller: bCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Harga Beli / gram')),
        const SizedBox(height: 8),
        TextField(controller: cCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Harga Pasar / gram')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
        FilledButton(onPressed: () async { await DbHelper.instance.upsertGold(GoldHolding(id: _uuid.v4(), label: lCtrl.text.trim(), grams: double.tryParse(gCtrl.text) ?? 0, buyPricePerGram: double.tryParse(bCtrl.text) ?? 0, currentPricePerGram: double.tryParse(cCtrl.text) ?? 0, updatedAt: DateTime.now().toUtc().toIso8601String())); if (ctx.mounted) Navigator.pop(ctx); widget.onReload(); }, child: const Text('Simpan')),
      ],
    ));
  }

  Future<void> _updateGold(GoldHolding au) async {
    final ctrl = TextEditingController(text: au.currentPricePerGram.toStringAsFixed(0));
    await showDialog(context: context, builder: (ctx) => AlertDialog(
      title: Text('Harga Terbaru: ${au.label}'),
      content: TextField(controller: ctrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Harga Pasar / gram')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
        FilledButton(onPressed: () async { await DbHelper.instance.upsertGold(GoldHolding(id: au.id, label: au.label, grams: au.grams, buyPricePerGram: au.buyPricePerGram, currentPricePerGram: double.tryParse(ctrl.text) ?? au.currentPricePerGram, updatedAt: DateTime.now().toUtc().toIso8601String())); if (ctx.mounted) Navigator.pop(ctx); widget.onReload(); }, child: const Text('Update')),
      ],
    ));
  }

  Future<void> _addDebt() async {
    final nCtrl = TextEditingController(), aCtrl = TextEditingController();
    String kind = 'debt';
    await showDialog(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setD) => AlertDialog(
      title: const Text('Tambah Utang / Piutang'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        SegmentedButton<String>(segments: const [ButtonSegment(value: 'debt', label: Text('Utang')), ButtonSegment(value: 'receivable', label: Text('Piutang'))], selected: {kind}, onSelectionChanged: (s) => setD(() => kind = s.first)),
        const SizedBox(height: 8),
        TextField(controller: nCtrl, decoration: const InputDecoration(labelText: 'Nama Orang / Cicilan')),
        const SizedBox(height: 8),
        TextField(controller: aCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Total Nominal (Rp)')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
        FilledButton(onPressed: () async { final a = double.tryParse(aCtrl.text) ?? 0; if (nCtrl.text.trim().isEmpty || a <= 0) return; await DbHelper.instance.upsertDebt(DebtItem(id: _uuid.v4(), personOrName: nCtrl.text.trim(), kind: kind, totalAmount: a, dueDate: '', updatedAt: DateTime.now().toUtc().toIso8601String())); if (ctx.mounted) Navigator.pop(ctx); widget.onReload(); }, child: const Text('Simpan')),
      ],
    )));
  }

  Future<void> _payDebt(DebtItem d) async {
    final ctrl = TextEditingController(text: d.remaining.toStringAsFixed(0));
    await showDialog(context: context, builder: (ctx) => AlertDialog(
      title: Text('Bayar: ${d.personOrName}'),
      content: TextField(controller: ctrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Nominal Pembayaran (Rp)')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
        FilledButton(onPressed: () async { final p = double.tryParse(ctrl.text) ?? 0; if (p <= 0) return; await DbHelper.instance.upsertDebt(DebtItem(id: d.id, personOrName: d.personOrName, kind: d.kind, totalAmount: d.totalAmount, paidAmount: d.paidAmount + p, dueDate: d.dueDate, note: d.note, updatedAt: DateTime.now().toUtc().toIso8601String())); if (ctx.mounted) Navigator.pop(ctx); widget.onReload(); }, child: const Text('Simpan')),
      ],
    ));
  }

  Future<void> _addRecurring() async {
    if (widget.wallets.isEmpty) return;
    final tCtrl = TextEditingController(), aCtrl = TextEditingController(), dCtrl = TextEditingController(text: '30');
    String type = 'expense';
    String? catId = widget.categories.where((c) => c.type == 'expense').firstOrNull?.id;
    await showDialog(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setD) => AlertDialog(
      title: const Text('Tambah Jadwal Rutin'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        SegmentedButton<String>(segments: const [ButtonSegment(value: 'expense', label: Text('Keluar')), ButtonSegment(value: 'income', label: Text('Masuk'))], selected: {type}, onSelectionChanged: (s) => setD(() { type = s.first; catId = widget.categories.where((c) => c.type == type).firstOrNull?.id; })),
        const SizedBox(height: 8),
        TextField(controller: tCtrl, decoration: const InputDecoration(labelText: 'Nama (Gaji / Internet)')),
        const SizedBox(height: 8),
        TextField(controller: aCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Nominal (Rp)')),
        const SizedBox(height: 8),
        TextField(controller: dCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Ulangi tiap (hari)')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
        FilledButton(onPressed: () async { final a = double.tryParse(aCtrl.text) ?? 0; if (tCtrl.text.trim().isEmpty || a <= 0) return; final days = int.tryParse(dCtrl.text) ?? 30; await DbHelper.instance.upsertRecurring(RecurringRule(id: _uuid.v4(), title: tCtrl.text.trim(), type: type, walletId: widget.wallets.first.id, categoryId: catId, amount: a, intervalDays: days, nextDueDate: DateTime.now().toUtc().add(Duration(days: days)).toIso8601String(), updatedAt: DateTime.now().toUtc().toIso8601String())); if (ctx.mounted) Navigator.pop(ctx); widget.onReload(); }, child: const Text('Simpan')),
      ],
    )));
  }
}
