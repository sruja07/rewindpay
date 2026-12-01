import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// RewindPay brand mark.
///
/// Combines a shield (safety), a rewind/backward arrow (pause & reconsider),
/// and a payment dot (digital payment identity) inside a gradient badge.
class RewindPayLogo extends StatelessWidget {
  const RewindPayLogo({super.key, this.size = 64});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: AppColors.purpleGradient,
        borderRadius: BorderRadius.circular(size * 0.34),
        boxShadow: [
          BoxShadow(
            color: AppColors.primaryViolet.withValues(alpha: 0.35),
            blurRadius: 20,
            spreadRadius: 2,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Center(
        child: SizedBox(
          width: size * 0.5,
          height: size * 0.5,
          child: CustomPaint(
            painter: _RewindPayMarkPainter(),
          ),
        ),
      ),
    );
  }
}

/// Draws the shield + rewind mark.
class _RewindPayMarkPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.white
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final center = size.center(Offset.zero);
    final shieldRadius = size.width * 0.42;

    // ---- Shield body (safety) ----
    final shieldPath = Path()
      ..moveTo(center.dx, center.dy - shieldRadius * 0.55)
      ..cubicTo(
        center.dx + shieldRadius * 0.55,
        center.dy - shieldRadius * 0.3,
        center.dx + shieldRadius * 0.75,
        center.dy + shieldRadius * 0.1,
        center.dx + shieldRadius * 0.35,
        center.dy + shieldRadius * 0.65,
      )
      ..cubicTo(
        center.dx + shieldRadius * 0.1,
        center.dy + shieldRadius * 0.95,
        center.dx,
        center.dy + shieldRadius * 0.7,
        center.dx,
        center.dy + shieldRadius * 0.7,
      )
      ..cubicTo(
        center.dx,
        center.dy + shieldRadius * 0.7,
        center.dx - shieldRadius * 0.1,
        center.dy + shieldRadius * 0.95,
        center.dx - shieldRadius * 0.35,
        center.dy + shieldRadius * 0.65,
      )
      ..cubicTo(
        center.dx - shieldRadius * 0.75,
        center.dy + shieldRadius * 0.1,
        center.dx - shieldRadius * 0.55,
        center.dy - shieldRadius * 0.3,
        center.dx,
        center.dy - shieldRadius * 0.55,
      )
      ..close();
    canvas.drawPath(shieldPath, paint);

    // ---- Rewind / backward arrow (pause & reconsider) ----
    final arrowPaint = Paint()
      ..color = AppColors.primaryViolet
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final arrowWidth = size.width * 0.26;
    final arrowHeight = size.width * 0.22;
    final arrowLeft = center.dx - arrowWidth * 0.5;
    final arrowTop = center.dy - arrowHeight * 0.5;

    final arrowPath = Path()
      // Left vertical bar
      ..addRect(Rect.fromLTWH(arrowLeft, arrowTop, arrowWidth * 0.42, arrowHeight))
      // Right vertical bar (slightly shorter, offset down)
      ..addRect(Rect.fromLTWH(
        arrowLeft + arrowWidth * 0.58,
        arrowTop + arrowHeight * 0.28,
        arrowWidth * 0.42,
        arrowHeight * 0.72,
      ))
      // Tail connecting the two bars (rewind look)
      ..moveTo(arrowLeft + arrowWidth * 0.42, arrowTop + arrowHeight * 0.42)
      ..lineTo(arrowLeft + arrowWidth * 0.58, arrowTop + arrowHeight * 0.55)
      ..lineTo(arrowLeft + arrowWidth * 0.42, arrowTop + arrowHeight * 0.68)
      ..close();
    canvas.drawPath(arrowPath, arrowPaint);

    // ---- Payment dot (digital payment identity) ----
    final dotPaint = Paint()
      ..color = AppColors.accentLavender
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawCircle(
      Offset(center.dx + shieldRadius * 0.5, center.dy - shieldRadius * 0.5),
      size.width * 0.09,
      dotPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RewindPayMarkPainter oldDelegate) => false;
}
