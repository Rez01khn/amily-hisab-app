import 'package:intl/intl.dart';

/// Paisa (int) -> "৳20,000" (poisha 0 hole .00 dekhabe na), "৳1,250.50" hole dekhabe.
/// Taka kokhono double e hisab na, sudhu display.
String taka(int paisa) {
  final negative = paisa < 0;
  final abs = paisa.abs();
  final whole = NumberFormat('#,##,##0').format(abs ~/ 100);
  final frac = abs % 100;
  final sign = negative ? '-' : '';
  if (frac == 0) return '$sign৳$whole';
  return '$sign৳$whole.${frac.toString().padLeft(2, '0')}';
}

/// User input "1250.50" or "১২৫০.৫০" -> 125050 paisa (integer).
int takaToPaisa(String input) {
  var normalized = input.trim().replaceAll(',', '').replaceAll('৳', '');
  for (var i = 0; i < _bnDigits.length; i++) {
    normalized = normalized.replaceAll(_bnDigits[i], '$i');
  }
  final v = double.tryParse(normalized) ?? 0;
  return (v * 100).round();
}

String paisaToInput(int paisa) =>
    paisa % 100 == 0 ? '${paisa ~/ 100}' : (paisa / 100).toStringAsFixed(2);

const _bnDigits = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
String bnDigits(Object value) =>
    value.toString().replaceAllMapped(RegExp(r'[0-9]'), (m) => _bnDigits[int.parse(m[0]!)]);

const _bnMonths = [
  'জানুয়ারি', 'ফেব্রুয়ারি', 'মার্চ', 'এপ্রিল', 'মে', 'জুন',
  'জুলাই', 'আগস্ট', 'সেপ্টেম্বর', 'অক্টোবর', 'নভেম্বর', 'ডিসেম্বর',
];

String monthLabel(String month, {bool bn = true}) {
  final d = DateTime.parse('$month-01');
  if (bn) return '${_bnMonths[d.month - 1]} ${bnDigits(d.year)}';
  return DateFormat('MMMM yyyy').format(d);
}

String dateLabel(DateTime d, {bool bn = true}) {
  if (bn) return '${bnDigits(d.day)} ${_bnMonths[d.month - 1]} ${bnDigits(d.year)}';
  return DateFormat('dd MMM yyyy').format(d);
}

String currentMonth() => DateFormat('yyyy-MM').format(DateTime.now());

String shiftMonth(String month, int delta) {
  final d = DateTime.parse('$month-01');
  final shifted = DateTime(d.year, d.month + delta, 1);
  return DateFormat('yyyy-MM').format(shifted);
}
