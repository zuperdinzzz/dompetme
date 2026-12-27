import '../models/finance_models.dart';

class ParsedQuickEntry {
  final String type, note;
  final double amount;
  final String? categoryId;
  ParsedQuickEntry({required this.type, required this.amount, required this.note, this.categoryId});
}

class QuickParser {
  static ParsedQuickEntry? parse(String raw, List<CategoryItem> categories) {
    final text = raw.trim();
    if (text.isEmpty) return null;

    final match = RegExp(r'(\d+(?:[.,]\d+)?)\s*(jt|juta|rb|ribu|k|m)?', caseSensitive: false).firstMatch(text);
    if (match == null) return null;

    final numStr = match.group(1)!.replaceAll('.', '').replaceAll(',', '.');
    double value = double.tryParse(numStr) ?? 0;
    final unit = (match.group(2) ?? '').toLowerCase();
    if (unit == 'rb' || unit == 'ribu' || unit == 'k') value *= 1000;
    if (unit == 'jt' || unit == 'juta' || unit == 'm') value *= 1000000;
    if (value <= 0) return null;

    final lower = text.toLowerCase();
    final isIncome = ['gaji', 'bonus', 'masuk', 'terima', 'jual', 'refund'].any(lower.contains);
    final type = isIncome ? 'income' : 'expense';

    String note = text.replaceFirst(match.group(0)!, '').trim();
    if (note.isEmpty) note = text;

    final typeCats = categories.where((c) => c.type == type).toList();
    String? matchedCatId;
    for (final c in typeCats) {
      if (c.name.toLowerCase().split(RegExp(r'[\s&/]+')).any((w) => w.length > 2 && lower.contains(w))) {
        matchedCatId = c.id;
        break;
      }
    }
    if (matchedCatId == null && type == 'expense') {
      if (['kopi', 'bakso', 'nasi', 'sarapan', 'snack'].any(lower.contains)) {
        matchedCatId = typeCats.where((c) => c.name.toLowerCase().contains('makan')).firstOrNull?.id;
      } else if (['bensin', 'parkir', 'gojek', 'grab', 'tol'].any(lower.contains)) {
        matchedCatId = typeCats.where((c) => c.name.toLowerCase().contains('transport')).firstOrNull?.id;
      } else if (['listrik', 'wifi', 'pulsa', 'kuota', 'air'].any(lower.contains)) {
        matchedCatId = typeCats.where((c) => c.name.toLowerCase().contains('tagihan')).firstOrNull?.id;
      }
    }
    matchedCatId ??= typeCats.firstOrNull?.id;
    return ParsedQuickEntry(type: type, amount: value, note: note, categoryId: matchedCatId);
  }
}
