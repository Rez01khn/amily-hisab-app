import 'package:intl/intl.dart';

/// Paisa (int) -> "৳1,250.50". Taka kokhono double e hisab na, sudhu display.
String taka(int paisa) {
  final negative = paisa < 0;
  final abs = paisa.abs();
  final whole = NumberFormat('#,##,##0').format(abs ~/ 100);
  final frac = (abs % 100).toString().padLeft(2, '0');
  return '${negative ? '-' : ''}৳$whole.$frac';
}

/// User input "1250.50" -> 125050 paisa (integer).
int takaToPaisa(String input) {
  final v = double.tryParse(input.trim().replaceAll(',', '')) ?? 0;
  return (v * 100).round();
}

String paisaToInput(int paisa) => (paisa / 100).toStringAsFixed(2);

String monthLabel(String month) {
  final d = DateTime.parse('$month-01');
  return DateFormat('MMMM yyyy').format(d);
}

String currentMonth() => DateFormat('yyyy-MM').format(DateTime.now());

String shiftMonth(String month, int delta) {
  final d = DateTime.parse('$month-01');
  final shifted = DateTime(d.year, d.month + delta, 1);
  return DateFormat('yyyy-MM').format(shifted);
}
