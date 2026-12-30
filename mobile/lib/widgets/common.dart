import 'package:flutter/material.dart';
import '../core/format.dart';

class MoneyText extends StatelessWidget {
  final int paisa;
  final TextStyle? style;
  const MoneyText(this.paisa, {super.key, this.style});
  @override
  Widget build(BuildContext context) =>
      Text(taka(paisa), style: style ?? const TextStyle(fontWeight: FontWeight.w600));
}

class SummaryCard extends StatelessWidget {
  final String label;
  final int paisa;
  final Color color;
  final IconData icon;
  const SummaryCard({super.key, required this.label, required this.paisa,
      required this.color, required this.icon});
  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Icon(icon, color: color, size: 18), const SizedBox(width: 6),
            Expanded(child: Text(label, style: const TextStyle(color: Colors.grey)))]),
          const SizedBox(height: 8),
          MoneyText(paisa, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: color)),
        ]),
      ),
    );
  }
}

/// Simple horizontal bar (category / budget usage).
class UsageBar extends StatelessWidget {
  final String label;
  final double percent; // 0-100+
  final String rightText;
  const UsageBar({super.key, required this.label, required this.percent, required this.rightText});
  @override
  Widget build(BuildContext context) {
    final color = percent >= 100 ? Colors.red : (percent >= 80 ? Colors.orange : Colors.teal);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(label)),
          Text(rightText, style: const TextStyle(fontWeight: FontWeight.w600)),
        ]),
        const SizedBox(height: 4),
        LinearProgressIndicator(
          value: (percent / 100).clamp(0.0, 1.0),
          color: color, backgroundColor: color.withOpacity(0.15), minHeight: 8,
          borderRadius: BorderRadius.circular(4),
        ),
      ]),
    );
  }
}

void showError(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red.shade700));
}
void showOk(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

class MonthSwitcher extends StatelessWidget {
  final String month;
  final ValueChanged<String> onChanged;
  const MonthSwitcher({super.key, required this.month, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      IconButton(icon: const Icon(Icons.chevron_left),
          onPressed: () => onChanged(shiftMonth(month, -1))),
      Text(monthLabel(month),
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      IconButton(icon: const Icon(Icons.chevron_right),
          onPressed: () => onChanged(shiftMonth(month, 1))),
    ]);
  }
}
