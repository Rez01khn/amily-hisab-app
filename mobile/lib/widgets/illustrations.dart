import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Soft mint or blush-pink background with subtle botanical leaf accents
/// at top-right and bottom-left (Screens 1, 2, 4, 5, 10).
class BotanicalBackground extends StatelessWidget {
  final Widget child;
  final Color baseColor;
  final Color leafColor;
  const BotanicalBackground({
    super.key,
    required this.child,
    this.baseColor = const Color(0xFFF3FAF7),
    this.leafColor = const Color(0xFFD5EDE3),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: baseColor,
      child: Stack(
        children: [
          Positioned(
            top: -20,
            right: -30,
            child: CustomPaint(
              size: const Size(160, 160),
              painter: _LeafClusterPainter(leafColor),
            ),
          ),
          Positioned(
            bottom: -30,
            left: -30,
            child: Transform.rotate(
              angle: math.pi,
              child: CustomPaint(
                size: const Size(170, 170),
                painter: _LeafClusterPainter(leafColor),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _LeafClusterPainter extends CustomPainter {
  final Color color;
  _LeafClusterPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = color.withOpacity(0.75);
    void drawLeaf(Offset center, double w, double h, double angle) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(angle);
      final path = Path()
        ..moveTo(0, -h / 2)
        ..quadraticBezierTo(w / 2, 0, 0, h / 2)
        ..quadraticBezierTo(-w / 2, 0, 0, -h / 2);
      canvas.drawPath(path, p);
      canvas.restore();
    }

    drawLeaf(Offset(size.width * 0.65, size.height * 0.35), 44, 110, -0.5);
    drawLeaf(Offset(size.width * 0.42, size.height * 0.48), 36, 90, -0.95);
    drawLeaf(Offset(size.width * 0.78, size.height * 0.58), 32, 82, -0.15);
  }

  @override
  bool shouldRepaint(covariant _LeafClusterPainter old) => old.color != color;
}

/// Welcome screen illustration: cozy home with green foliage + family of 3 holding hands.
class FamilyHouseIllustration extends StatelessWidget {
  final double height;
  const FamilyHouseIllustration({super.key, this.height = 200});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(height * 1.15, height),
      painter: _FamilyHousePainter(),
    );
  }
}

class _FamilyHousePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Ground shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(w * 0.5, h * 0.92), width: w * 0.86, height: h * 0.1),
      Paint()..color = const Color(0xFFD5EDE3),
    );

    // Background foliage bushes
    final bushPaint = Paint()..color = const Color(0xFFB5E0CE);
    canvas.drawCircle(Offset(w * 0.18, h * 0.68), h * 0.16, bushPaint);
    canvas.drawCircle(Offset(w * 0.82, h * 0.68), h * 0.16, bushPaint);
    canvas.drawCircle(Offset(w * 0.28, h * 0.56), h * 0.12, Paint()..color = const Color(0xFFCDEBE0));
    canvas.drawCircle(Offset(w * 0.72, h * 0.56), h * 0.12, Paint()..color = const Color(0xFFCDEBE0));

    // House body
    final houseRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(w * 0.24, h * 0.38, w * 0.52, h * 0.48),
      const Radius.circular(8),
    );
    canvas.drawRRect(houseRect, Paint()..color = const Color(0xFFFDFBF2));
    canvas.drawRRect(
      houseRect,
      Paint()
        ..color = const Color(0xFFD8E6DF)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );

    // House windows
    final winPaint = Paint()..color = const Color(0xFFD8EFE6);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.29, h * 0.48, w * 0.11, h * 0.11), const Radius.circular(3)),
      winPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.60, h * 0.48, w * 0.11, h * 0.11), const Radius.circular(3)),
      winPaint,
    );

    // House roof
    final roof = Path()
      ..moveTo(w * 0.17, h * 0.41)
      ..lineTo(w * 0.50, h * 0.14)
      ..lineTo(w * 0.83, h * 0.41)
      ..close();
    canvas.drawPath(roof, Paint()..color = const Color(0xFF147D61));

    // Chimney
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.66, h * 0.18, w * 0.06, h * 0.14), const Radius.circular(3)),
      Paint()..color = const Color(0xFF0B5D47),
    );

    // Family silhouettes (Father left, Child middle, Mother right)
    final sil = Paint()..color = const Color(0xFF0A4F3C);
    // Father
    canvas.drawCircle(Offset(w * 0.37, h * 0.53), h * 0.048, sil);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.325, h * 0.59, w * 0.09, h * 0.18), const Radius.circular(8)),
      sil,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.335, h * 0.75, w * 0.03, h * 0.14), const Radius.circular(4)),
      sil,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.375, h * 0.75, w * 0.03, h * 0.14), const Radius.circular(4)),
      sil,
    );

    // Child
    canvas.drawCircle(Offset(w * 0.50, h * 0.66), h * 0.036, sil);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.468, h * 0.705, w * 0.064, h * 0.11), const Radius.circular(6)),
      sil,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.474, h * 0.80, w * 0.022, h * 0.09), const Radius.circular(3)),
      sil,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.504, h * 0.80, w * 0.022, h * 0.09), const Radius.circular(3)),
      sil,
    );

    // Mother
    canvas.drawCircle(Offset(w * 0.63, h * 0.55), h * 0.045, sil);
    final dress = Path()
      ..moveTo(w * 0.59, h * 0.61)
      ..lineTo(w * 0.67, h * 0.61)
      ..lineTo(w * 0.695, h * 0.81)
      ..lineTo(w * 0.565, h * 0.81)
      ..close();
    canvas.drawPath(dress, sil);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.60, h * 0.80, w * 0.024, h * 0.09), const Radius.circular(3)),
      sil,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.636, h * 0.80, w * 0.024, h * 0.09), const Radius.circular(3)),
      sil,
    );

    // Holding hands connecting lines
    final handPaint = Paint()
      ..color = const Color(0xFF0A4F3C)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round;
    canvas.drawLine(Offset(w * 0.41, h * 0.65), Offset(w * 0.47, h * 0.72), handPaint);
    canvas.drawLine(Offset(w * 0.53, h * 0.72), Offset(w * 0.59, h * 0.66), handPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Hero Balance Card right-side wallet + gold coins illustration (Screen 3).
class WalletCoinsIllustration extends StatelessWidget {
  final double size;
  const WalletCoinsIllustration({super.key, this.size = 90});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size(size, size), painter: _WalletCoinsPainter());
  }
}

class _WalletCoinsPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Gold coins peeking out of wallet
    final coinPaint = Paint()..color = const Color(0xFFF4B942);
    final coinRim = Paint()
      ..color = const Color(0xFFE09F24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    canvas.drawCircle(Offset(w * 0.52, h * 0.30), w * 0.14, coinPaint);
    canvas.drawCircle(Offset(w * 0.52, h * 0.30), w * 0.14, coinRim);
    canvas.drawCircle(Offset(w * 0.68, h * 0.36), w * 0.13, coinPaint);
    canvas.drawCircle(Offset(w * 0.68, h * 0.36), w * 0.13, coinRim);

    // Wallet back
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.18, h * 0.36, w * 0.68, h * 0.48), const Radius.circular(12)),
      Paint()..color = const Color(0xFF1A9E78),
    );
    // Wallet front
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.14, h * 0.42, w * 0.68, h * 0.46), const Radius.circular(12)),
      Paint()..color = const Color(0xFF22B58A),
    );
    // Wallet clasp
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.62, h * 0.57, w * 0.24, h * 0.16), const Radius.circular(8)),
      Paint()..color = const Color(0xFF0E6C53),
    );
    canvas.drawCircle(Offset(w * 0.70, h * 0.65), 4, Paint()..color = const Color(0xFFF4B942));
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Happy family illustration for Success Screen (Screen 10).
class HappyFamilyIllustration extends StatelessWidget {
  final double height;
  const HappyFamilyIllustration({super.key, this.height = 190});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(size: Size(height * 1.15, height), painter: _HappyFamilyPainter());
  }
}

class _HappyFamilyPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Green leaves backdrop
    final leaf1 = Paint()..color = const Color(0xFF289672);
    final leaf2 = Paint()..color = const Color(0xFF53B893);
    canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.22, h * 0.66), width: w * 0.24, height: h * 0.42), leaf1);
    canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.78, h * 0.66), width: w * 0.24, height: h * 0.42), leaf1);
    canvas.drawCircle(Offset(w * 0.50, h * 0.62), h * 0.30, Paint()..color = const Color(0xFFD9F0E6));
    canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.16, h * 0.76), width: w * 0.18, height: h * 0.28), leaf2);
    canvas.drawOval(Rect.fromCenter(center: Offset(w * 0.84, h * 0.76), width: w * 0.18, height: h * 0.28), leaf2);

    // Father (left, coral/red shirt)
    final skin = Paint()..color = const Color(0xFFF3C3A3);
    final hair = Paint()..color = const Color(0xFF243038);
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.28, h * 0.48, w * 0.24, h * 0.42), const Radius.circular(24)),
      Paint()..color = const Color(0xFFE55C54),
    );
    canvas.drawCircle(Offset(w * 0.40, h * 0.34), h * 0.105, skin);
    canvas.drawArc(
      Rect.fromCircle(center: Offset(w * 0.40, h * 0.32), radius: h * 0.11),
      math.pi, math.pi, true, hair,
    );

    // Mother (right, warm yellow/peach)
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.48, h * 0.50, w * 0.24, h * 0.40), const Radius.circular(24)),
      Paint()..color = const Color(0xFFF2B66D),
    );
    canvas.drawCircle(Offset(w * 0.60, h * 0.37), h * 0.11, hair);
    canvas.drawCircle(Offset(w * 0.60, h * 0.38), h * 0.095, skin);

    // Child (center front, mint shirt)
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.40, h * 0.66, w * 0.20, h * 0.26), const Radius.circular(18)),
      Paint()..color = const Color(0xFF289672),
    );
    canvas.drawCircle(Offset(w * 0.50, h * 0.56), h * 0.08, skin);
    canvas.drawArc(
      Rect.fromCircle(center: Offset(w * 0.50, h * 0.545), radius: h * 0.084),
      math.pi, math.pi, true, hair,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Green house roof outline above family avatars (Screen 6).
class FamilyRoofPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF147D61)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final path = Path()
      ..moveTo(size.width * 0.08, size.height * 0.85)
      ..lineTo(size.width * 0.50, size.height * 0.12)
      ..lineTo(size.width * 0.92, size.height * 0.85);
    canvas.drawPath(path, paint);

    // Chimney
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.72, size.height * 0.18, 12, 22),
        const Radius.circular(3),
      ),
      Paint()..color = const Color(0xFF147D61),
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Rounded-top gradient bar chart for Home Dashboard (Screen 3).
class MonthlyBarChart extends StatelessWidget {
  final List<String> labels;
  final List<double> values; // normalized 0.0 - 1.0
  final int activeIndex;
  const MonthlyBarChart({
    super.key,
    required this.labels,
    required this.values,
    required this.activeIndex,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 126,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          for (var i = 0; i < labels.length; i++)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  Expanded(
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: FractionallySizedBox(
                        heightFactor: values[i].clamp(0.12, 1.0),
                        child: Container(
                          width: 18,
                          decoration: BoxDecoration(
                            borderRadius: const BorderRadius.vertical(top: Radius.circular(10)),
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: i == activeIndex
                                  ? [const Color(0xFF0A664F), const Color(0xFF3CB592)]
                                  : [const Color(0xFF289672), const Color(0xFFB3E3D2)],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    labels[i],
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: i == activeIndex ? FontWeight.bold : FontWeight.w500,
                      color: i == activeIndex ? const Color(0xFF0A5C47) : const Color(0xFF6B7E78),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Donut / Ring chart for Hisab Analytics screen (Screen 7).
class IncomeExpenseDonut extends StatelessWidget {
  final double incomeRatio; // 0.0 - 1.0
  final String centerAmount;
  final String centerLabel;
  final double size;
  const IncomeExpenseDonut({
    super.key,
    required this.incomeRatio,
    required this.centerAmount,
    required this.centerLabel,
    this.size = 136,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _DonutPainter(incomeRatio),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                centerAmount,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF132B24),
                ),
              ),
              Text(
                centerLabel,
                style: const TextStyle(fontSize: 12, color: Color(0xFF6B7E78)),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  final double incomeRatio;
  _DonutPainter(this.incomeRatio);

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = size.width * 0.16;
    final rect = Rect.fromLTWH(stroke / 2, stroke / 2, size.width - stroke, size.height - stroke);
    final bgPaint = Paint()
      ..color = const Color(0xFFEBF2EF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke;
    canvas.drawArc(rect, 0, math.pi * 2, false, bgPaint);

    final ratio = incomeRatio.clamp(0.0, 1.0);
    if (ratio > 0) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        math.pi * 2 * ratio,
        false,
        Paint()
          ..color = const Color(0xFF189874)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke,
      );
    }
    if (ratio < 1.0) {
      canvas.drawArc(
        rect,
        -math.pi / 2 + math.pi * 2 * ratio,
        math.pi * 2 * (1.0 - ratio),
        false,
        Paint()
          ..color = const Color(0xFFE94D4D)
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter old) => old.incomeRatio != incomeRatio;
}
