import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import '../models/finance_models.dart';
import '../utils/app_strings.dart';

class AnalyticsPage extends StatefulWidget {
  final String lang;
  final List<TransactionItem> transactions;
  final List<CategoryItem> categories;
  final String Function(double) money;

  const AnalyticsPage({
    super.key,
    required this.lang,
    required this.transactions,
    required this.categories,
    required this.money,
  });

  @override
  State<AnalyticsPage> createState() => _AnalyticsPageState();
}

class _AnalyticsPageState extends State<AnalyticsPage> {
  DateTime _selected = DateTime(DateTime.now().year, DateTime.now().month);
  bool _yearly = false;

  static const _palette = [
    Color(0xFF0F766E), Color(0xFF2563EB), Color(0xFFF59E0B),
    Color(0xFFEF4444), Color(0xFF8B5CF6), Color(0xFF10B981),
    Color(0xFFEC4899), Color(0xFF64748B),
  ];

  static const _mEn = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  static const _mId = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];
  static const _mFullEn = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August', 'September', 'October', 'November', 'December'];
  static const _mFullId = ['Januari', 'Februari', 'Maret', 'April', 'Mei', 'Juni', 'Juli', 'Agustus', 'September', 'Oktober', 'November', 'Desember'];

  String t(String k) => L10n.t(widget.lang, k);
  String _mShort(int m) => (widget.lang == 'id' || widget.lang == 'ms' ? _mId : _mEn)[m - 1];
  String _mFull(int m) => (widget.lang == 'id' || widget.lang == 'ms' ? _mFullId : _mFullEn)[m - 1];

  String _catName(String? id) {
    final raw = widget.categories.where((c) => c.id == id).firstOrNull?.name;
    return raw == null ? t('category') : L10n.translateCategory(widget.lang, raw);
  }

  void _shift(int delta) {
    setState(() {
      _selected = _yearly
          ? DateTime(_selected.year + delta, _selected.month)
          : DateTime(_selected.year, _selected.month + delta);
    });
  }

  Future<void> _pickMonthYear() async {
    int tempYear = _selected.year;
    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => setD(() => tempYear--)),
              Text('$tempYear', style: const TextStyle(fontWeight: FontWeight.bold)),
              IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => setD(() => tempYear++)),
            ],
          ),
          content: _yearly
              ? FilledButton(
                  onPressed: () {
                    setState(() => _selected = DateTime(tempYear, _selected.month));
                    Navigator.pop(ctx);
                  },
                  child: Text('$tempYear'),
                )
              : SizedBox(
                  width: 280,
                  child: GridView.count(
                    shrinkWrap: true,
                    crossAxisCount: 3,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 2.0,
                    children: List.generate(12, (i) {
                      final active = tempYear == _selected.year && (i + 1) == _selected.month;
                      return ChoiceChip(
                        label: Center(child: Text(_mShort(i + 1))),
                        selected: active,
                        onSelected: (_) {
                          setState(() => _selected = DateTime(tempYear, i + 1));
                          Navigator.pop(ctx);
                        },
                      );
                    }),
                  ),
                ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final periodTx = widget.transactions.where((tx) {
      final dt = DateTime.parse(tx.date).toLocal();
      return _yearly ? dt.year == _selected.year : (dt.year == _selected.year && dt.month == _selected.month);
    }).toList();

    final income = periodTx.where((tx) => tx.type == 'income').fold(0.0, (s, tx) => s + tx.amount);
    final expense = periodTx.where((tx) => tx.type == 'expense').fold(0.0, (s, tx) => s + tx.amount);
    final net = income - expense;
    final rate = income > 0 ? ((net / income) * 100).clamp(-999.0, 100.0) : 0.0;

    // Breakdown kategori pengeluaran
    final catMap = <String, double>{};
    for (final tx in periodTx.where((tx) => tx.type == 'expense')) {
      final name = _catName(tx.categoryId);
      catMap[name] = (catMap[name] ?? 0) + tx.amount;
    }
    final catEntries = catMap.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    // Data tren grafik batang (6 bulan terakhir s/d bulan dipilih, atau 12 bulan untuk mode Tahunan)
    final bars = <_BarPoint>[];
    if (_yearly) {
      for (int m = 1; m <= 12; m++) {
        final inc = widget.transactions.where((tx) {
          final dt = DateTime.parse(tx.date).toLocal();
          return tx.type == 'income' && dt.year == _selected.year && dt.month == m;
        }).fold(0.0, (s, tx) => s + tx.amount);
        final exp = widget.transactions.where((tx) {
          final dt = DateTime.parse(tx.date).toLocal();
          return tx.type == 'expense' && dt.year == _selected.year && dt.month == m;
        }).fold(0.0, (s, tx) => s + tx.amount);
        bars.add(_BarPoint(_mShort(m), inc, exp));
      }
    } else {
      for (int offset = -5; offset <= 0; offset++) {
        final d = DateTime(_selected.year, _selected.month + offset);
        final inc = widget.transactions.where((tx) {
          final dt = DateTime.parse(tx.date).toLocal();
          return tx.type == 'income' && dt.year == d.year && dt.month == d.month;
        }).fold(0.0, (s, tx) => s + tx.amount);
        final exp = widget.transactions.where((tx) {
          final dt = DateTime.parse(tx.date).toLocal();
          return tx.type == 'expense' && dt.year == d.year && dt.month == d.month;
        }).fold(0.0, (s, tx) => s + tx.amount);
        bars.add(_BarPoint(_mShort(d.month), inc, exp));
      }
    }

    final topExpenses = periodTx.where((tx) => tx.type == 'expense').toList()
      ..sort((a, b) => b.amount.compareTo(a.amount));

    final periodLabel = _yearly ? '${_selected.year}' : '${_mFull(_selected.month)} ${_selected.year}';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Selector Bulan / Tahun + Toggle Bulanan/Tahunan
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Column(children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => _shift(-1)),
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: _pickMonthYear,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      child: Row(mainAxisSize: MainAxisSize.min, children: [
                        const Icon(Icons.calendar_month_outlined, size: 18),
                        const SizedBox(width: 8),
                        Text(periodLabel, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                        const Icon(Icons.arrow_drop_down, size: 20),
                      ]),
                    ),
                  ),
                  IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => _shift(1)),
                ],
              ),
              const SizedBox(height: 4),
              SegmentedButton<bool>(
                segments: [
                  ButtonSegment(value: false, label: Text(t('monthly'))),
                  ButtonSegment(value: true, label: Text(t('yearly'))),
                ],
                selected: {_yearly},
                onSelectionChanged: (s) => setState(() => _yearly = s.first),
              ),
              const SizedBox(height: 4),
            ]),
          ),
        ),
        const SizedBox(height: 8),

        // KPI 2x2 Grid
        Row(children: [
          Expanded(child: _kpi(t('income'), widget.money(income), const Color(0xFF0F766E))),
          const SizedBox(width: 8),
          Expanded(child: _kpi(t('expense'), widget.money(expense), const Color(0xFFEF4444))),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: _kpi(t('net_cashflow'), widget.money(net), net >= 0 ? const Color(0xFF0F766E) : const Color(0xFFEF4444))),
          const SizedBox(width: 8),
          Expanded(child: _kpi(t('savings_rate'), '${rate.toStringAsFixed(1)}%', rate >= 0 ? const Color(0xFF2563EB) : const Color(0xFFEF4444))),
        ]),
        const SizedBox(height: 12),

        // Grafik Batang Arus Kas
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                Text(t('cashflow_trend'), style: const TextStyle(fontWeight: FontWeight.bold)),
                Row(children: [
                  _legend(const Color(0xFF14B8A6), t('in_short')),
                  const SizedBox(width: 10),
                  _legend(const Color(0xFFEF4444), t('out_short')),
                ]),
              ]),
              const SizedBox(height: 14),
              SizedBox(
                height: 170,
                width: double.infinity,
                child: CustomPaint(
                  painter: _BarChartPainter(bars, Theme.of(context).colorScheme.onSurfaceVariant),
                ),
              ),
            ]),
          ),
        ),
        const SizedBox(height: 12),

        // Grafik Donut & Breakdown Kategori
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('expense_breakdown'), style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 14),
              if (catEntries.isEmpty)
                Padding(padding: const EdgeInsets.all(16), child: Center(child: Text(t('no_expense_data'))))
              else ...[
                Center(
                  child: SizedBox(
                    width: 150,
                    height: 150,
                    child: CustomPaint(
                      painter: _DonutPainter(
                        catEntries.map((e) => e.value).toList(),
                        _palette,
                        Theme.of(context).cardTheme.color ?? Theme.of(context).colorScheme.surface,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                ...List.generate(catEntries.length, (i) {
                  final e = catEntries[i];
                  final pct = expense > 0 ? (e.value / expense * 100) : 0.0;
                  final col = _palette[i % _palette.length];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Column(children: [
                      Row(children: [
                        CircleAvatar(radius: 5, backgroundColor: col),
                        const SizedBox(width: 8),
                        Expanded(child: Text(e.key, style: const TextStyle(fontWeight: FontWeight.w500))),
                        Text('${pct.toStringAsFixed(0)}%', style: TextStyle(color: col, fontWeight: FontWeight.bold, fontSize: 12)),
                        const SizedBox(width: 10),
                        Text(widget.money(e.value), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      ]),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(value: expense > 0 ? e.value / expense : 0, color: col, minHeight: 5, borderRadius: BorderRadius.circular(4)),
                    ]),
                  );
                }),
              ],
            ]),
          ),
        ),
        const SizedBox(height: 12),

        // Top 5 Pengeluaran Terbesar
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(t('top_expenses'), style: const TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              if (topExpenses.isEmpty)
                Padding(padding: const EdgeInsets.all(12), child: Center(child: Text(t('no_expense_data'))))
              else
                ...List.generate(math.min(5, topExpenses.length), (i) {
                  final tx = topExpenses[i];
                  final dt = DateFormat('dd MMM yyyy').format(DateTime.parse(tx.date).toLocal());
                  return ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(radius: 14, child: Text('${i + 1}', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold))),
                    title: Text(tx.note.isNotEmpty ? tx.note : _catName(tx.categoryId), maxLines: 1, overflow: TextOverflow.ellipsis),
                    subtitle: Text('${_catName(tx.categoryId)} • $dt', style: const TextStyle(fontSize: 11)),
                    trailing: Text(widget.money(tx.amount), style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFFEF4444))),
                  );
                }),
            ]),
          ),
        ),
      ],
    );
  }

  Widget _kpi(String label, String value, Color color) => Card(
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall),
            const SizedBox(height: 4),
            Text(value, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: color)),
          ]),
        ),
      );

  Widget _legend(Color c, String label) => Row(children: [
        Container(width: 9, height: 9, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 11)),
      ]);
}

class _BarPoint {
  final String label;
  final double income, expense;
  _BarPoint(this.label, this.income, this.expense);
}

class _BarChartPainter extends CustomPainter {
  final List<_BarPoint> points;
  final Color labelColor;
  _BarChartPainter(this.points, this.labelColor);

  @override
  void paint(Canvas canvas, Size size) {
    if (points.isEmpty) return;
    double maxVal = 0;
    for (final p in points) {
      maxVal = math.max(maxVal, math.max(p.income, p.expense));
    }
    if (maxVal <= 0) maxVal = 1;

    final chartH = size.height - 24;
    final gridPaint = Paint()..color = labelColor.withValues(alpha: 0.14)..strokeWidth = 1;
    for (int i = 0; i <= 3; i++) {
      final y = chartH * i / 3;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }

    final slotW = size.width / points.length;
    final barW = math.min(14.0, slotW * 0.28);
    final incPaint = Paint()..color = const Color(0xFF14B8A6);
    final expPaint = Paint()..color = const Color(0xFFEF4444);

    for (int i = 0; i < points.length; i++) {
      final p = points[i];
      final cx = slotW * i + slotW / 2;
      final ih = (p.income / maxVal) * (chartH - 6);
      final eh = (p.expense / maxVal) * (chartH - 6);

      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx - barW - 1.5, chartH - ih, barW, ih), const Radius.circular(4)), incPaint);
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx + 1.5, chartH - eh, barW, eh), const Radius.circular(4)), expPaint);

      final tp = TextPainter(
        text: TextSpan(text: p.label, style: TextStyle(color: labelColor, fontSize: 10)),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(cx - tp.width / 2, chartH + 6));
    }
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter old) => true;
}

class _DonutPainter extends CustomPainter {
  final List<double> values;
  final List<Color> colors;
  final Color holeColor;
  _DonutPainter(this.values, this.colors, this.holeColor);

  @override
  void paint(Canvas canvas, Size size) {
    final total = values.fold(0.0, (s, v) => s + v);
    if (total <= 0) return;
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    double start = -math.pi / 2;
    for (int i = 0; i < values.length; i++) {
      final sweep = (values[i] / total) * math.pi * 2;
      canvas.drawArc(rect, start, sweep, true, Paint()..color = colors[i % colors.length]);
      start += sweep;
    }
    canvas.drawCircle(Offset(size.width / 2, size.height / 2), size.width * 0.30, Paint()..color = holeColor);
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) => true;
}
