import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/finance_models.dart';
import '../utils/app_strings.dart';

class AnalyticsPage extends StatefulWidget {
  final String lang;
  final List<Wallet> wallets;
  final List<TransactionItem> transactions;
  final List<CategoryItem> categories;
  final String Function(double) money;

  const AnalyticsPage({
    super.key,
    required this.lang,
    required this.wallets,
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
  int _subTab = 0; // 0 = Analitik, 1 = Laporan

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
  bool get _isId => widget.lang == 'id' || widget.lang == 'ms';
  String _mShort(int m) => (_isId ? _mId : _mEn)[m - 1];
  String _mFull(int m) => (_isId ? _mFullId : _mFullEn)[m - 1];
  String get _periodLabel => _yearly ? '${_selected.year}' : '${_mFull(_selected.month)} ${_selected.year}';

  Wallet? _walletById(String? id) => widget.wallets.where((w) => w.id == id).firstOrNull;
  String _wName(String? id) { final n = _walletById(id)?.name; return n == null ? '-' : L10n.translateWallet(widget.lang, n); }
  String _catName(String? id) { final n = widget.categories.where((c) => c.id == id).firstOrNull?.name; return n == null ? t('category') : L10n.translateCategory(widget.lang, n); }

  void _shift(int d) => setState(() {
    _selected = _yearly ? DateTime(_selected.year + d, _selected.month) : DateTime(_selected.year, _selected.month + d);
  });

  Future<void> _pickMonthYear() async {
    int y = _selected.year;
    await showDialog(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx, setD) => AlertDialog(
      title: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => setD(() => y--)),
        Text('$y', style: L10n.numStyle(size: 18)),
        IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => setD(() => y++)),
      ]),
      content: _yearly
          ? FilledButton(onPressed: () { setState(() => _selected = DateTime(y, _selected.month)); Navigator.pop(ctx); }, child: Text('$y', style: L10n.numStyle()))
          : SizedBox(width: 280, child: GridView.count(
              shrinkWrap: true, crossAxisCount: 3, mainAxisSpacing: 8, crossAxisSpacing: 8, childAspectRatio: 2.0,
              children: List.generate(12, (i) => ChoiceChip(
                label: Center(child: Text(_mShort(i + 1))),
                selected: y == _selected.year && (i + 1) == _selected.month,
                onSelected: (_) { setState(() => _selected = DateTime(y, i + 1)); Navigator.pop(ctx); },
              )),
            )),
    )));
  }

  Future<void> _printPdf(List<TransactionItem> periodTx, double inc, double exp, List<MapEntry<String, double>> catEntries) async {
    final doc = pw.Document();
    final net = inc - exp;
    final rows = periodTx.map((tx) => [
      DateFormat('yyyy-MM-dd').format(DateTime.parse(tx.date).toLocal()),
      tx.type.toUpperCase(),
      _wName(tx.walletId),
      tx.type == 'transfer' ? _wName(tx.toWalletId) : _catName(tx.categoryId),
      tx.note,
      L10n.formatMoney(widget.lang, tx.amount),
    ]).toList();

    doc.addPage(pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      build: (_) => [
        pw.Header(level: 0, child: pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceBetween, children: [
          pw.Text('DompetMe - ${t('tab_report')}', style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: PdfColor.fromInt(0xFF0F766E))),
          pw.Text(_periodLabel, style: const pw.TextStyle(fontSize: 12)),
        ])),
        pw.SizedBox(height: 8),
        pw.Row(children: [
          _pdfBox(t('income'), L10n.formatMoney(widget.lang, inc), 0xFF0F766E),
          pw.SizedBox(width: 8),
          _pdfBox(t('expense'), L10n.formatMoney(widget.lang, exp), 0xFFEF4444),
          pw.SizedBox(width: 8),
          _pdfBox(t('net_cashflow'), L10n.formatMoney(widget.lang, net), net >= 0 ? 0xFF0F766E : 0xFFEF4444),
        ]),
        pw.SizedBox(height: 16),
        pw.Text(t('cat_summary'), style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 6),
        pw.TableHelper.fromTextArray(
          headers: [t('category'), t('amount')],
          data: catEntries.map((e) => [e.key, L10n.formatMoney(widget.lang, e.value)]).toList(),
        ),
        pw.SizedBox(height: 16),
        pw.Text(t('tx_list'), style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold)),
        pw.SizedBox(height: 6),
        pw.TableHelper.fromTextArray(
          headers: ['Date', 'Type', t('wallet'), t('category'), t('note'), t('amount')],
          data: rows,
          cellStyle: const pw.TextStyle(fontSize: 8),
          headerStyle: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
        ),
      ],
    ));

    await Printing.layoutPdf(name: 'DompetMe-Report-${_selected.year}-${_selected.month}.pdf', onLayout: (_) async => doc.save());
  }

  pw.Widget _pdfBox(String label, String val, int hex) => pw.Expanded(
    child: pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(border: pw.Border.all(color: PdfColor.fromInt(hex)), borderRadius: pw.BorderRadius.circular(6)),
      child: pw.Column(crossAxisAlignment: pw.CrossAxisAlignment.start, children: [
        pw.Text(label, style: const pw.TextStyle(fontSize: 9)),
        pw.SizedBox(height: 4),
        pw.Text(val, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, color: PdfColor.fromInt(hex))),
      ]),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final periodTx = widget.transactions.where((tx) {
      final dt = DateTime.parse(tx.date).toLocal();
      return _yearly ? dt.year == _selected.year : (dt.year == _selected.year && dt.month == _selected.month);
    }).toList();

    final inc = periodTx.where((tx) => tx.type == 'income').fold(0.0, (s, tx) => s + tx.amount);
    final exp = periodTx.where((tx) => tx.type == 'expense').fold(0.0, (s, tx) => s + tx.amount);
    final net = inc - exp;
    final rate = inc > 0 ? ((net / inc) * 100).clamp(-999.0, 100.0) : 0.0;

    final catMap = <String, double>{};
    for (final tx in periodTx.where((tx) => tx.type == 'expense')) {
      final n = _catName(tx.categoryId);
      catMap[n] = (catMap[n] ?? 0) + tx.amount;
    }
    final catEntries = catMap.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 40),
      children: [
        // Submenu Analitik / Laporan
        SegmentedButton<int>(
          segments: [
            ButtonSegment(value: 0, icon: const Icon(Icons.analytics_outlined, size: 18), label: Text(t('tab_analytics'))),
            ButtonSegment(value: 1, icon: const Icon(Icons.description_outlined, size: 18), label: Text(t('tab_report'))),
          ],
          selected: {_subTab},
          onSelectionChanged: (s) => setState(() => _subTab = s.first),
        ),
        const SizedBox(height: 10),
        // Selector Bulan / Tahun
        Card(child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => _shift(-1)),
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: _pickMonthYear,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    const Icon(Icons.calendar_month_outlined, size: 18),
                    const SizedBox(width: 8),
                    Text(_periodLabel, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    const Icon(Icons.arrow_drop_down, size: 20),
                  ]),
                ),
              ),
              IconButton(icon: const Icon(Icons.chevron_right), onPressed: () => _shift(1)),
            ]),
            SegmentedButton<bool>(
              segments: [ButtonSegment(value: false, label: Text(t('monthly'))), ButtonSegment(value: true, label: Text(t('yearly')))],
              selected: {_yearly},
              onSelectionChanged: (s) => setState(() => _yearly = s.first),
            ),
            const SizedBox(height: 4),
          ]),
        )),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: _kpi(t('income'), widget.money(inc), const Color(0xFF0F766E))),
          const SizedBox(width: 8),
          Expanded(child: _kpi(t('expense'), widget.money(exp), const Color(0xFFEF4444))),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          Expanded(child: _kpi(t('net_cashflow'), widget.money(net), net >= 0 ? const Color(0xFF0F766E) : const Color(0xFFEF4444))),
          const SizedBox(width: 8),
          Expanded(child: _kpi(t('savings_rate'), '${rate.toStringAsFixed(1)}%', rate >= 0 ? const Color(0xFF2563EB) : const Color(0xFFEF4444))),
        ]),
        const SizedBox(height: 12),
        if (_subTab == 0) ..._buildAnalytics(periodTx, exp, catEntries) else ..._buildReport(periodTx, inc, exp, catEntries),
      ],
    );
  }

  List<Widget> _buildAnalytics(List<TransactionItem> periodTx, double exp, List<MapEntry<String, double>> catEntries) {
    final bars = <_BarPoint>[];
    if (_yearly) {
      for (int m = 1; m <= 12; m++) {
        final i = widget.transactions.where((tx) { final dt = DateTime.parse(tx.date).toLocal(); return tx.type == 'income' && dt.year == _selected.year && dt.month == m; }).fold(0.0, (s, tx) => s + tx.amount);
        final e = widget.transactions.where((tx) { final dt = DateTime.parse(tx.date).toLocal(); return tx.type == 'expense' && dt.year == _selected.year && dt.month == m; }).fold(0.0, (s, tx) => s + tx.amount);
        bars.add(_BarPoint(_mShort(m), i, e));
      }
    } else {
      for (int o = -5; o <= 0; o++) {
        final d = DateTime(_selected.year, _selected.month + o);
        final i = widget.transactions.where((tx) { final dt = DateTime.parse(tx.date).toLocal(); return tx.type == 'income' && dt.year == d.year && dt.month == d.month; }).fold(0.0, (s, tx) => s + tx.amount);
        final e = widget.transactions.where((tx) { final dt = DateTime.parse(tx.date).toLocal(); return tx.type == 'expense' && dt.year == d.year && dt.month == d.month; }).fold(0.0, (s, tx) => s + tx.amount);
        bars.add(_BarPoint(_mShort(d.month), i, e));
      }
    }
    final top = periodTx.where((tx) => tx.type == 'expense').toList()..sort((a, b) => b.amount.compareTo(a.amount));

    return [
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(t('cashflow_trend'), style: const TextStyle(fontWeight: FontWeight.bold)),
          Row(children: [_legend(const Color(0xFF14B8A6), t('in_short')), const SizedBox(width: 10), _legend(const Color(0xFFEF4444), t('out_short'))]),
        ]),
        const SizedBox(height: 14),
        SizedBox(height: 170, width: double.infinity, child: CustomPaint(painter: _BarChartPainter(bars, Theme.of(context).colorScheme.onSurfaceVariant))),
      ]))),
      const SizedBox(height: 8),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t('expense_breakdown'), style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 14),
        if (catEntries.isEmpty) Center(child: Padding(padding: const EdgeInsets.all(16), child: Text(t('no_expense_data'))))
        else ...[
          Center(child: SizedBox(width: 150, height: 150, child: CustomPaint(painter: _DonutPainter(catEntries.map((e) => e.value).toList(), _palette, Theme.of(context).cardTheme.color ?? Theme.of(context).colorScheme.surface)))),
          const SizedBox(height: 16),
          ...List.generate(catEntries.length, (i) {
            final e = catEntries[i], col = _palette[i % _palette.length], pct = exp > 0 ? e.value / exp * 100 : 0.0;
            return Padding(padding: const EdgeInsets.only(bottom: 10), child: Column(children: [
              Row(children: [
                CircleAvatar(radius: 5, backgroundColor: col), const SizedBox(width: 8),
                Expanded(child: Text(e.key, style: const TextStyle(fontWeight: FontWeight.w500))),
                Text('${pct.toStringAsFixed(0)}%', style: L10n.numStyle(size: 12, color: col)), const SizedBox(width: 10),
                Text(widget.money(e.value), style: L10n.numStyle(size: 13, weight: FontWeight.w600)),
              ]),
              const SizedBox(height: 4),
              LinearProgressIndicator(value: exp > 0 ? e.value / exp : 0, color: col, minHeight: 5, borderRadius: BorderRadius.circular(4)),
            ]));
          }),
        ],
      ]))),
      const SizedBox(height: 8),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t('top_expenses'), style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (top.isEmpty) Center(child: Padding(padding: const EdgeInsets.all(12), child: Text(t('no_expense_data'))))
        else ...List.generate(math.min(5, top.length), (i) {
          final tx = top[i], dt = DateFormat('dd MMM yyyy').format(DateTime.parse(tx.date).toLocal());
          return ListTile(
            dense: true, contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(radius: 14, child: Text('${i + 1}', style: L10n.numStyle(size: 12))),
            title: Text(tx.note.isNotEmpty ? tx.note : _catName(tx.categoryId), maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text('${_catName(tx.categoryId)} • $dt', style: const TextStyle(fontSize: 11)),
            trailing: Text(widget.money(tx.amount), style: L10n.numStyle(size: 13, color: const Color(0xFFEF4444))),
          );
        }),
      ]))),
    ];
  }

  List<Widget> _buildReport(List<TransactionItem> periodTx, double inc, double exp, List<MapEntry<String, double>> catEntries) {
    return [
      SizedBox(
        width: double.infinity,
        child: FilledButton.icon(
          onPressed: () => _printPdf(periodTx, inc, exp, catEntries),
          icon: const Icon(Icons.picture_as_pdf_outlined),
          label: Text('${t('print_pdf')} ($_periodLabel)'),
        ),
      ),
      const SizedBox(height: 12),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t('wallet_summary'), style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        ...widget.wallets.map((w) {
          final col = Color(w.colorValue);
          return ListTile(
            dense: true, contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(radius: 12, backgroundColor: col.withValues(alpha: 0.16), child: Icon(Icons.wallet_rounded, size: 14, color: col)),
            title: Text(L10n.translateWallet(widget.lang, w.name), style: const TextStyle(fontWeight: FontWeight.w600)),
            trailing: Text(widget.money(w.currentBalance), style: L10n.numStyle(size: 13, color: col)),
          );
        }),
      ]))),
      const SizedBox(height: 8),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(t('tx_list'), style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (periodTx.isEmpty) Center(child: Padding(padding: const EdgeInsets.all(12), child: Text(t('no_tx'))))
        else ...periodTx.map((tx) {
          final wc = Color(_walletById(tx.walletId)?.colorValue ?? 0xFF0F766E);
          final dt = DateFormat('dd MMM').format(DateTime.parse(tx.date).toLocal());
          final tc = tx.type == 'income' ? const Color(0xFF0F766E) : (tx.type == 'transfer' ? Colors.blue : const Color(0xFFEF4444));
          return ListTile(
            dense: true, contentPadding: EdgeInsets.zero,
            leading: Container(width: 8, height: 8, decoration: BoxDecoration(color: wc, shape: BoxShape.circle)),
            title: Text(tx.note.isNotEmpty ? tx.note : _catName(tx.categoryId), maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text('$dt • ${_wName(tx.walletId)}', style: TextStyle(fontSize: 11, color: wc)),
            trailing: Text(widget.money(tx.amount), style: L10n.numStyle(size: 12, color: tc)),
          );
        }),
      ]))),
    ];
  }

  Widget _kpi(String label, String val, Color c) => Card(margin: EdgeInsets.zero, child: Padding(
    padding: const EdgeInsets.all(14),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(label, style: Theme.of(context).textTheme.bodySmall),
      const SizedBox(height: 4),
      Text(val, overflow: TextOverflow.ellipsis, style: L10n.numStyle(size: 15, color: c)),
    ]),
  ));

  Widget _legend(Color c, String l) => Row(children: [
    Container(width: 9, height: 9, decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(3))),
    const SizedBox(width: 4),
    Text(l, style: const TextStyle(fontSize: 11)),
  ]);
}

class _BarPoint { final String label; final double income, expense; _BarPoint(this.label, this.income, this.expense); }

class _BarChartPainter extends CustomPainter {
  final List<_BarPoint> pts;
  final Color lc;
  _BarChartPainter(this.pts, this.lc);

  @override
  void paint(Canvas c, Size s) {
    if (pts.isEmpty) return;
    double mx = pts.fold(0.0, (m, p) => math.max(m, math.max(p.income, p.expense)));
    if (mx <= 0) mx = 1;
    final ch = s.height - 24;
    final gp = Paint()..color = lc.withValues(alpha: 0.14)..strokeWidth = 1;
    for (int i = 0; i <= 3; i++) { c.drawLine(Offset(0, ch * i / 3), Offset(s.width, ch * i / 3), gp); }
    final sw = s.width / pts.length, bw = math.min(14.0, sw * 0.28);
    final ip = Paint()..color = const Color(0xFF14B8A6), ep = Paint()..color = const Color(0xFFEF4444);
    for (int i = 0; i < pts.length; i++) {
      final p = pts[i], cx = sw * i + sw / 2;
      final ih = (p.income / mx) * (ch - 6), eh = (p.expense / mx) * (ch - 6);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx - bw - 1.5, ch - ih, bw, ih), const Radius.circular(4)), ip);
      c.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(cx + 1.5, ch - eh, bw, eh), const Radius.circular(4)), ep);
      final tp = TextPainter(text: TextSpan(text: p.label, style: TextStyle(color: lc, fontSize: 10)), textDirection: TextDirection.ltr)..layout();
      tp.paint(c, Offset(cx - tp.width / 2, ch + 6));
    }
  }

  @override
  bool shouldRepaint(covariant _BarChartPainter o) => true;
}

class _DonutPainter extends CustomPainter {
  final List<double> vals;
  final List<Color> cols;
  final Color hole;
  _DonutPainter(this.vals, this.cols, this.hole);

  @override
  void paint(Canvas c, Size s) {
    final tot = vals.fold(0.0, (a, b) => a + b);
    if (tot <= 0) return;
    final r = Rect.fromLTWH(0, 0, s.width, s.height);
    double st = -math.pi / 2;
    for (int i = 0; i < vals.length; i++) {
      final sw = (vals[i] / tot) * math.pi * 2;
      c.drawArc(r, st, sw, true, Paint()..color = cols[i % cols.length]);
      st += sw;
    }
    c.drawCircle(Offset(s.width / 2, s.height / 2), s.width * 0.30, Paint()..color = hole);
  }

  @override
  bool shouldRepaint(covariant _DonutPainter o) => true;
}
