import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import '../database/db_helper.dart';
import '../models/finance_models.dart';

class AssetsPage extends StatelessWidget {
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

  static const _uuid = Uuid();
  String _walletName(String id) => wallets.where((w) => w.id == id).firstOrNull?.name ?? '-';

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final expenseCats = categories.where((c) => c.type == 'expense').toList();

    double spentForCat(String catId) => transactions.where((t) {
          final dt = DateTime.parse(t.date).toLocal();
          return t.type == 'expense' && t.categoryId == catId && dt.year == now.year && dt.month == now.month;
        }).fold(0.0, (s, t) => s + t.amount);

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Anggaran Kategori (Bulan Ini)', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        ...expenseCats.map((c) {
          final spent = spentForCat(c.id);
          final limit = c.budgetLimit;
          final ratio = limit > 0 ? (spent / limit).clamp(0.0, 1.0) : 0.0;
          final color = limit <= 0 ? Colors.grey : (spent > limit ? Colors.red : (ratio >= 0.8 ? Colors.orange : Colors.green));
          final status = limit <= 0 ? 'Tanpa Batas' : (spent > limit ? 'Lewat Batas!' : (ratio >= 0.8 ? 'Hampir Habis' : 'Aman'));

          return Card(
            child: ListTile(
              title: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(c.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                Text(status, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
              ]),
              subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const SizedBox(height: 6),
                if (limit > 0) LinearProgressIndicator(value: ratio, color: color, minHeight: 7, borderRadius: BorderRadius.circular(4)),
                const SizedBox(height: 4),
                Text(limit > 0 ? '${money(spent)} / ${money(limit)}' : 'Terpakai: ${money(spent)}'),
              ]),
              trailing: IconButton(icon: const Icon(Icons.edit, size: 18), onPressed: () => _editBudget(context, c)),
            ),
          );
        }),
        const Divider(height: 28),
        _header(context, 'Kantong (Pos Anggaran Dompet)', () => _addPocket(context)),
        ...pockets.map((pk) => Card(
              child: ListTile(
                leading: const Icon(Icons.account_balance_wallet),
                title: Text(pk.name),
                subtitle: Text('${_walletName(pk.walletId)} • Jatah/bln: ${money(pk.monthlyBudget)}'),
                trailing: Text('Sisa ${money(pk.currentBalance)}', style: TextStyle(fontWeight: FontWeight.bold, color: pk.currentBalance <= pk.lowThreshold ? Colors.red : Colors.green)),
              ),
            )),
        const Divider(height: 28),
        _header(context, 'Target Tabungan (Goals)', () => _addGoal(context)),
        ...goals.map((g) {
          final ratio = g.targetAmount > 0 ? (g.savedAmount / g.targetAmount).clamp(0.0, 1.0) : 0.0;
          return Card(
            child: ListTile(
              title: Text(g.name, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const SizedBox(height: 6),
                LinearProgressIndicator(value: ratio, minHeight: 7, borderRadius: BorderRadius.circular(4)),
                const SizedBox(height: 4),
                Text('${money(g.savedAmount)} / ${money(g.targetAmount)} (${(ratio * 100).toStringAsFixed(0)}%)'),
              ]),
              trailing: IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: () => _addGoalProgress(context, g)),
            ),
          );
        }),
        const Divider(height: 28),
        _header(context, 'Tabungan Emas (Antam / XAU)', () => _addGold(context)),
        ...gold.map((au) {
          final profit = au.unrealizedProfit;
          return Card(
            child: ListTile(
              leading: const CircleAvatar(backgroundColor: Colors.amber, child: Icon(Icons.workspace_premium, color: Colors.black)),
              title: Text('${au.label} (${au.grams} gr)'),
              subtitle: Text('Nilai: ${money(au.currentValue)} • Harga: ${money(au.currentPricePerGram)}/gr'),
              trailing: Text('${profit >= 0 ? '+' : ''}${money(profit)}', style: TextStyle(fontWeight: FontWeight.bold, color: profit >= 0 ? Colors.green : Colors.red)),
              onTap: () => _updateGold(context, au),
            ),
          );
        }),
        const Divider(height: 28),
        _header(context, 'Utang, Cicilan & Piutang', () => _addDebt(context)),
        ...debts.map((d) {
          final isDebt = d.kind == 'debt';
          return Card(
            child: ListTile(
              leading: CircleAvatar(backgroundColor: (isDebt ? Colors.red : Colors.teal).withValues(alpha: 0.15), child: Icon(isDebt ? Icons.credit_card : Icons.handshake, color: isDebt ? Colors.red : Colors.teal)),
              title: Text('${isDebt ? "Utang" : "Piutang"}: ${d.personOrName}'),
              subtitle: Text('Sisa: ${money(d.remaining)} dari ${money(d.totalAmount)}'),
              trailing: d.remaining > 0 ? TextButton(onPressed: () => _payDebt(context, d), child: const Text('Bayar')) : const Chip(label: Text('Lunas')),
            ),
          );
        }),
        const Divider(height: 28),
        _header(context, 'Transaksi Berulang', () => _addRecurring(context)),
        ...recurring.map((r) => Card(
              child: ListTile(
                leading: const Icon(Icons.repeat),
                title: Text(r.title),
                subtitle: Text('${money(r.amount)} tiap ${r.intervalDays} hari • Berikutnya: ${r.nextDueDate.substring(0, 10)}'),
                trailing: IconButton(icon: const Icon(Icons.delete_outline), onPressed: () async { await DbHelper.instance.softDelete('recurring_rules', r.id); onReload(); }),
              ),
            )),
        const SizedBox(height: 80),
      ],
    );
  }

  Widget _header(BuildContext ctx, String title, VoidCallback onAdd) => Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [Expanded(child: Text(title, style: Theme.of(ctx).textTheme.titleMedium)), TextButton.icon(onPressed: onAdd, icon: const Icon(Icons.add), label: const Text('Tambah'))],
      );

  Future<void> _editBudget(BuildContext context, CategoryItem c) async {
    final ctrl = TextEditingController(text: c.budgetLimit.toStringAsFixed(0));
    await showDialog(context: context, builder: (ctx) => AlertDialog(
      title: Text('Anggaran: ${c.name}'),
      content: TextField(controller: ctrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Batas Bulanan (Rp)')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
        FilledButton(onPressed: () async { await DbHelper.instance.upsertCategory(CategoryItem(id: c.id, name: c.name, type: c.type, budgetLimit: double.tryParse(ctrl.text) ?? 0, updatedAt: DateTime.now().toUtc().toIso8601String())); if (ctx.mounted) Navigator.pop(ctx); onReload(); }, child: const Text('Simpan')),
      ],
    ));
  }

  Future<void> _addPocket(BuildContext context) async {
    if (wallets.isEmpty) return;
    final nCtrl = TextEditingController(), bCtrl = TextEditingController(text: '500000');
    String wId = wallets.first.id;
    await showDialog(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setD) => AlertDialog(
      title: const Text('Tambah Kantong'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        DropdownButtonFormField<String>(initialValue: wId, items: wallets.map((w) => DropdownMenuItem(value: w.id, child: Text(w.name))).toList(), onChanged: (v) => setD(() => wId = v!), decoration: const InputDecoration(labelText: 'Dompet Induk')),
        TextField(controller: nCtrl, decoration: const InputDecoration(labelText: 'Nama Kantong')),
        TextField(controller: bCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Alokasi Bulanan')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
        FilledButton(onPressed: () async { if (nCtrl.text.trim().isEmpty) return; await DbHelper.instance.upsertPocket(Pocket(id: _uuid.v4(), walletId: wId, name: nCtrl.text.trim(), monthlyBudget: double.tryParse(bCtrl.text) ?? 0, updatedAt: DateTime.now().toUtc().toIso8601String())); if (ctx.mounted) Navigator.pop(ctx); onReload(); }, child: const Text('Simpan')),
      ],
    )));
  }

  Future<void> _addGoal(BuildContext context) async {
    final nCtrl = TextEditingController(), tCtrl = TextEditingController();
    await showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Tambah Target Tabungan'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: nCtrl, decoration: const InputDecoration(labelText: 'Nama Target')),
        TextField(controller: tCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Target Nominal (Rp)')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
        FilledButton(onPressed: () async { final t = double.tryParse(tCtrl.text) ?? 0; if (nCtrl.text.trim().isEmpty || t <= 0) return; await DbHelper.instance.upsertGoal(SavingsGoal(id: _uuid.v4(), name: nCtrl.text.trim(), targetAmount: t, deadline: '', updatedAt: DateTime.now().toUtc().toIso8601String())); if (ctx.mounted) Navigator.pop(ctx); onReload(); }, child: const Text('Simpan')),
      ],
    ));
  }

  Future<void> _addGoalProgress(BuildContext context, SavingsGoal g) async {
    final ctrl = TextEditingController();
    await showDialog(context: context, builder: (ctx) => AlertDialog(
      title: Text('Setor ke ${g.name}'),
      content: TextField(controller: ctrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Nominal Setoran (Rp)')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
        FilledButton(onPressed: () async { final a = double.tryParse(ctrl.text) ?? 0; if (a <= 0) return; await DbHelper.instance.upsertGoal(SavingsGoal(id: g.id, name: g.name, targetAmount: g.targetAmount, savedAmount: g.savedAmount + a, deadline: g.deadline, updatedAt: DateTime.now().toUtc().toIso8601String())); if (ctx.mounted) Navigator.pop(ctx); onReload(); }, child: const Text('Tambah')),
      ],
    ));
  }

  Future<void> _addGold(BuildContext context) async {
    final lCtrl = TextEditingController(text: 'Emas Antam'), gCtrl = TextEditingController(text: '1'), bCtrl = TextEditingController(text: '1500000'), cCtrl = TextEditingController(text: '1550000');
    await showDialog(context: context, builder: (ctx) => AlertDialog(
      title: const Text('Tambah Aset Emas'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: lCtrl, decoration: const InputDecoration(labelText: 'Label')),
        TextField(controller: gCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Berat (gram)')),
        TextField(controller: bCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Harga Beli / gram')),
        TextField(controller: cCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Harga Pasar / gram')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
        FilledButton(onPressed: () async { await DbHelper.instance.upsertGold(GoldHolding(id: _uuid.v4(), label: lCtrl.text.trim(), grams: double.tryParse(gCtrl.text) ?? 0, buyPricePerGram: double.tryParse(bCtrl.text) ?? 0, currentPricePerGram: double.tryParse(cCtrl.text) ?? 0, updatedAt: DateTime.now().toUtc().toIso8601String())); if (ctx.mounted) Navigator.pop(ctx); onReload(); }, child: const Text('Simpan')),
      ],
    ));
  }

  Future<void> _updateGold(BuildContext context, GoldHolding au) async {
    final ctrl = TextEditingController(text: au.currentPricePerGram.toStringAsFixed(0));
    await showDialog(context: context, builder: (ctx) => AlertDialog(
      title: Text('Update Harga: ${au.label}'),
      content: TextField(controller: ctrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Harga Pasar / gram')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
        FilledButton(onPressed: () async { await DbHelper.instance.upsertGold(GoldHolding(id: au.id, label: au.label, grams: au.grams, buyPricePerGram: au.buyPricePerGram, currentPricePerGram: double.tryParse(ctrl.text) ?? au.currentPricePerGram, updatedAt: DateTime.now().toUtc().toIso8601String())); if (ctx.mounted) Navigator.pop(ctx); onReload(); }, child: const Text('Update')),
      ],
    ));
  }

  Future<void> _addDebt(BuildContext context) async {
    final nCtrl = TextEditingController(), aCtrl = TextEditingController();
    String kind = 'debt';
    await showDialog(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setD) => AlertDialog(
      title: const Text('Tambah Utang / Piutang'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        SegmentedButton<String>(segments: const [ButtonSegment(value: 'debt', label: Text('Utang')), ButtonSegment(value: 'receivable', label: Text('Piutang'))], selected: {kind}, onSelectionChanged: (s) => setD(() => kind = s.first)),
        TextField(controller: nCtrl, decoration: const InputDecoration(labelText: 'Nama Orang / Cicilan')),
        TextField(controller: aCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Total Nominal (Rp)')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
        FilledButton(onPressed: () async { final a = double.tryParse(aCtrl.text) ?? 0; if (nCtrl.text.trim().isEmpty || a <= 0) return; await DbHelper.instance.upsertDebt(DebtItem(id: _uuid.v4(), personOrName: nCtrl.text.trim(), kind: kind, totalAmount: a, dueDate: '', updatedAt: DateTime.now().toUtc().toIso8601String())); if (ctx.mounted) Navigator.pop(ctx); onReload(); }, child: const Text('Simpan')),
      ],
    )));
  }

  Future<void> _payDebt(BuildContext context, DebtItem d) async {
    final ctrl = TextEditingController(text: d.remaining.toStringAsFixed(0));
    await showDialog(context: context, builder: (ctx) => AlertDialog(
      title: Text('Bayar ${d.personOrName}'),
      content: TextField(controller: ctrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Nominal Pembayaran (Rp)')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
        FilledButton(onPressed: () async { final p = double.tryParse(ctrl.text) ?? 0; if (p <= 0) return; await DbHelper.instance.upsertDebt(DebtItem(id: d.id, personOrName: d.personOrName, kind: d.kind, totalAmount: d.totalAmount, paidAmount: d.paidAmount + p, dueDate: d.dueDate, note: d.note, updatedAt: DateTime.now().toUtc().toIso8601String())); if (ctx.mounted) Navigator.pop(ctx); onReload(); }, child: const Text('Simpan')),
      ],
    ));
  }

  Future<void> _addRecurring(BuildContext context) async {
    if (wallets.isEmpty) return;
    final tCtrl = TextEditingController(), aCtrl = TextEditingController(), dCtrl = TextEditingController(text: '30');
    String type = 'expense';
    String? catId = categories.where((c) => c.type == 'expense').firstOrNull?.id;
    await showDialog(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setD) => AlertDialog(
      title: const Text('Tambah Jadwal Berulang'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        SegmentedButton<String>(segments: const [ButtonSegment(value: 'expense', label: Text('Keluar')), ButtonSegment(value: 'income', label: Text('Masuk'))], selected: {type}, onSelectionChanged: (s) => setD(() { type = s.first; catId = categories.where((c) => c.type == type).firstOrNull?.id; })),
        TextField(controller: tCtrl, decoration: const InputDecoration(labelText: 'Nama (Gaji / Internet)')),
        TextField(controller: aCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Nominal (Rp)')),
        TextField(controller: dCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Ulangi tiap (hari)')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
        FilledButton(onPressed: () async { final a = double.tryParse(aCtrl.text) ?? 0; if (tCtrl.text.trim().isEmpty || a <= 0) return; final days = int.tryParse(dCtrl.text) ?? 30; await DbHelper.instance.upsertRecurring(RecurringRule(id: _uuid.v4(), title: tCtrl.text.trim(), type: type, walletId: wallets.first.id, categoryId: catId, amount: a, intervalDays: days, nextDueDate: DateTime.now().toUtc().add(Duration(days: days)).toIso8601String(), updatedAt: DateTime.now().toUtc().toIso8601String())); if (ctx.mounted) Navigator.pop(ctx); onReload(); }, child: const Text('Simpan')),
      ],
    )));
  }
}
