import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/format.dart';
import '../core/providers.dart';

const tealDark = Color(0xFF0A5C47);
const tealMain = Color(0xFF0E7C66);
const tealBright = Color(0xFF0D9B75);
const incomeColor = Color(0xFF0D9B75);
const expenseColor = Color(0xFFEF6B72);
const appBg = Color(0xFFF1FAF6);
const cardBg = Color(0xFFFFFFFF);
const mintBg = Color(0xFFE0F3EC);
const mintSoft = Color(0xFFF1FAF6);
const pinkBg = Color(0xFFFDEBED);
const pinkText = Color(0xFFEF6B72);
const textDark = Color(0xFF132B24);
const textMuted = Color(0xFF6B7E78);
const borderLight = Color(0xFFE3ECE8);

Color parseHexColor(String? hex, [Color fallback = tealMain]) {
  if (hex == null || hex.isEmpty) return fallback;
  final clean = hex.replaceFirst('#', '');
  if (clean.length == 6) {
    final v = int.tryParse('FF$clean', radix: 16);
    if (v != null) return Color(v);
  }
  return fallback;
}

class MoneyText extends StatelessWidget {
  final int paisa;
  final TextStyle? style;
  const MoneyText(this.paisa, {super.key, this.style});
  @override
  Widget build(BuildContext context) =>
      Text(taka(paisa), style: style ?? const TextStyle(fontWeight: FontWeight.w600));
}

/// Avatar with first letter of the registered name.
class AvatarInitial extends StatelessWidget {
  final String name;
  final bool earning;
  final double radius;
  const AvatarInitial(this.name, {super.key, this.earning = true, this.radius = 22});
  @override
  Widget build(BuildContext context) {
    final letter = name.trim().isEmpty ? '?' : name.trim()[0].toUpperCase();
    return CircleAvatar(
      radius: radius,
      backgroundColor: earning ? tealMain : const Color(0xFFE3E8E6),
      child: Text(letter,
          style: TextStyle(
              color: earning ? Colors.white : const Color(0xFF5A6B66),
              fontWeight: FontWeight.bold,
              fontSize: radius * 0.8)),
    );
  }
}

/// Section title + optional "সব দেখুন >" action (mockup style).
class SectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;
  const SectionHeader({super.key, required this.title, this.actionLabel, this.onAction});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8),
      child: Row(children: [
        Expanded(child: Text(title,
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold))),
        if (actionLabel != null && onAction != null)
          InkWell(
            onTap: onAction,
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Text(actionLabel!,
                  style: const TextStyle(color: tealMain, fontWeight: FontWeight.w600)),
              const Icon(Icons.chevron_right, size: 18, color: tealMain),
            ]),
          ),
      ]),
    );
  }
}

/// Dashed outline button (mockup: "+ সদস্য যোগ করো").
class DashedButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  const DashedButton({super.key, required this.label, required this.icon, required this.onTap});
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: CustomPaint(
        painter: _DashedBorderPainter(),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(vertical: 14),
          alignment: Alignment.center,
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 18, color: tealMain),
            const SizedBox(width: 6),
            Text(label,
                style: const TextStyle(color: tealMain, fontWeight: FontWeight.w600)),
          ]),
        ),
      ),
    );
  }
}

class _DashedBorderPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = tealMain.withOpacity(0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final rrect = RRect.fromRectAndRadius(
        Offset.zero & size, const Radius.circular(14));
    final path = Path()..addRRect(rrect);
    const dash = 6.0, gap = 4.0;
    for (final metric in path.computeMetrics()) {
      var dist = 0.0;
      while (dist < metric.length) {
        canvas.drawPath(metric.extractPath(dist, dist + dash), paint);
        dist += dash + gap;
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Simple horizontal bar (category / budget usage).
class UsageBar extends StatelessWidget {
  final String label;
  final double percent; // 0-100+
  final String rightText;
  const UsageBar({super.key, required this.label, required this.percent, required this.rightText});
  @override
  Widget build(BuildContext context) {
    final color = percent >= 100 ? Colors.red : (percent >= 80 ? Colors.orange : tealMain);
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

/// Category icon from seeded icon name / category name.
IconData categoryIcon(String? icon, String? name) {
  switch (icon) {
    case 'home': return Icons.home_outlined;
    case 'shopping-basket': return Icons.shopping_basket_outlined;
    case 'cleaning': return Icons.cleaning_services_outlined;
    case 'receipt': return Icons.receipt_long_outlined;
    case 'bus': return Icons.directions_bus_outlined;
    case 'utensils': return Icons.restaurant_outlined;
    case 'bag': return Icons.shopping_bag_outlined;
    case 'send': return Icons.send_outlined;
    case 'heart': return Icons.medical_services_outlined;
    case 'school': return Icons.school_outlined;
    case 'credit-card': return Icons.credit_card_outlined;
    case 'piggy-bank': return Icons.savings_outlined;
    case 'user': return Icons.person_outline;
    case 'gift': return Icons.card_giftcard_outlined;
    case 'dots': return Icons.more_horiz;
  }
  final n = (name ?? '').toLowerCase();
  if (n.contains('bhara') || n.contains('rent')) return Icons.home_outlined;
  if (n.contains('bazar')) return Icons.shopping_basket_outlined;
  if (n.contains('bill')) return Icons.receipt_long_outlined;
  if (n.contains('transport')) return Icons.directions_bus_outlined;
  if (n.contains('khawa') || n.contains('food')) return Icons.restaurant_outlined;
  if (n.contains('shopping')) return Icons.shopping_bag_outlined;
  if (n.contains('medicine') || n.contains('doctor')) return Icons.medical_services_outlined;
  if (n.contains('savings') || n.contains('dps')) return Icons.savings_outlined;
  return Icons.category_outlined;
}

IconData accountIcon(String type) => switch (type) {
      'bank' => Icons.account_balance_outlined,
      'bkash' || 'nagad' => Icons.phone_android_outlined,
      'card' => Icons.credit_card_outlined,
      _ => Icons.payments_outlined,
    };

void showError(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red.shade700));
}
void showOk(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}

/// Month selector pill (mockup: জানুয়ারি ২০২৭ with arrows).
class MonthSwitcher extends ConsumerWidget {
  final String month;
  final ValueChanged<String> onChanged;
  const MonthSwitcher({super.key, required this.month, required this.onChanged});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final bn = ref.watch(banglaProvider);
    return Container(
      decoration: BoxDecoration(
        color: mintBg,
        borderRadius: BorderRadius.circular(999),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        InkWell(
          onTap: () => onChanged(shiftMonth(month, -1)),
          child: const Padding(
            padding: EdgeInsets.all(4),
            child: Icon(Icons.chevron_left, size: 18, color: tealDark),
          ),
        ),
        const Icon(Icons.calendar_month_outlined, size: 16, color: tealDark),
        const SizedBox(width: 4),
        Text(monthLabel(month, bn: bn),
            style: const TextStyle(fontWeight: FontWeight.w600, color: tealDark)),
        InkWell(
          onTap: () => onChanged(shiftMonth(month, 1)),
          child: const Padding(
            padding: EdgeInsets.all(4),
            child: Icon(Icons.chevron_right, size: 18, color: tealDark),
          ),
        ),
      ]),
    );
  }
}
