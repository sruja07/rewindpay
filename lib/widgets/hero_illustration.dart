import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

/// Hero illustration for the welcome screen.
///
/// Shows a smartphone with a simplified payment interface, wrapped in a
/// protective shield, with a rewind symbol and floating security elements.
class HeroIllustration extends StatelessWidget {
  const HeroIllustration({
    super.key,
    required this.animation,
    this.width = 300,
  });

  /// Vertical float animation value (0.0 - 1.0).
  final Animation<double> animation;
  final double width;

  @override
  Widget build(BuildContext context) {
    final float = animation.value;

    return SizedBox(
      width: width,
      height: width * 0.92,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Soft purple circular gradients (background depth)
          Positioned.fill(
            child: _BackgroundGlows(),
          ),
          // Protective shield surrounding the phone (behind)
          Positioned(
            top: width * 0.02,
            child: SizedBox(
              width: width * 0.82,
              height: width * 0.82,
              child: CustomPaint(
                painter: _ShieldSilhouettePainter(),
              ),
            ),
          ),
          // Floating rewind symbol
          Positioned(
            top: width * 0.06,
            left: width * 0.08,
            child: Transform.translate(
              offset: Offset(0, -float * 6),
              child: const _FloatingSymbol(
                icon: Icons.undo,
                size: 26,
                color: AppColors.primaryViolet,
              ),
            ),
          ),
          // Smartphone with simplified payment interface
          Positioned(
            top: width * 0.06,
            child: SizedBox(
              width: width * 0.52,
              height: width * 0.9,
              child: _SmartphoneCard(float: float),
            ),
          ),
          // Floating security elements (right side)
          Positioned(
            right: width * 0.04,
            bottom: width * 0.14,
            child: Transform.translate(
              offset: Offset(0, float * 5),
              child: const _FloatingSymbol(
                icon: Icons.security,
                size: 20,
                color: AppColors.accentLavender,
              ),
            ),
          ),
          // Floating check mark (lower left)
          Positioned(
            left: width * 0.04,
            bottom: width * 0.1,
            child: Transform.translate(
              offset: Offset(0, -float * 4),
              child: const _FloatingSymbol(
                icon: Icons.check_circle,
                size: 20,
                color: AppColors.primaryViolet,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Soft purple circular gradients behind the illustration.
class _BackgroundGlows extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _GlowPainter(),
    );
  }
}

class _GlowPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);

    final glows = [
      _Glow(Offset(center.dx * 0.55, center.dy * 0.45), size.width * 0.42,
          AppColors.deepPurple.withValues(alpha: 0.08)),
      _Glow(Offset(center.dx * 1.45, center.dy * 0.35), size.width * 0.5,
          AppColors.primaryViolet.withValues(alpha: 0.06)),
      _Glow(Offset(center.dx * 0.3, center.dy * 1.55), size.width * 0.46,
          AppColors.accentLavender.withValues(alpha: 0.05)),
      _Glow(Offset(center.dx * 1.7, center.dy * 1.35), size.width * 0.4,
          AppColors.deepPurple.withValues(alpha: 0.04)),
    ];

    for (final glow in glows) {
      final paint = Paint()..color = glow.color;
      canvas.drawCircle(glow.center, glow.radius, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GlowPainter oldDelegate) => false;
}

class _Glow {
  final Offset center;
  final double radius;
  final Color color;
  _Glow(this.center, this.radius, this.color);
}

/// Protective shield silhouette behind the phone.
class _ShieldSilhouettePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppColors.white
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;

    final center = size.center(Offset.zero);
    final r = size.width * 0.42;

    final path = Path()
      ..moveTo(center.dx, center.dy - r * 0.5)
      ..cubicTo(
        center.dx + r * 0.5,
        center.dy - r * 0.25,
        center.dx + r * 0.72,
        center.dy + r * 0.05,
        center.dx + r * 0.32,
        center.dy + r * 0.62,
      )
      ..cubicTo(
        center.dx + r * 0.1,
        center.dy + r * 0.9,
        center.dx,
        center.dy + r * 0.66,
        center.dx,
        center.dy + r * 0.66,
      )
      ..cubicTo(
        center.dx,
        center.dy + r * 0.66,
        center.dx - r * 0.1,
        center.dy + r * 0.9,
        center.dx - r * 0.32,
        center.dy + r * 0.62,
      )
      ..cubicTo(
        center.dx - r * 0.72,
        center.dy + r * 0.05,
        center.dx - r * 0.5,
        center.dy - r * 0.25,
        center.dx,
        center.dy - r * 0.5,
      )
      ..close();
    canvas.drawPath(path, paint);

    // Inner highlight edge for depth
    final stroke = Paint()
      ..color = AppColors.accentLavender.withValues(alpha: 0.35)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..isAntiAlias = true;
    canvas.drawPath(path, stroke);
  }

  @override
  bool shouldRepaint(covariant _ShieldSilhouettePainter oldDelegate) => false;
}

/// Smartphone card showing a simplified payment interface.
class _SmartphoneCard extends StatelessWidget {
  const _SmartphoneCard({required this.float});

  final double float;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: AppColors.deepPurple.withValues(alpha: 0.10),
            blurRadius: 24,
            spreadRadius: 1,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            // Phone status bar
            Container(
              height: 14,
              color: AppColors.background,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(width: 10, height: 4, decoration: _pill()),
                  Container(width: 6, height: 4, decoration: _pill()),
                  Container(width: 4, height: 4, decoration: _pill()),
                ],
              ),
            ),
            const SizedBox(height: 10),
            // Payment header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Container(
                    width: 30,
                    height: 30,
                    decoration: BoxDecoration(
                      color: AppColors.deepPurple.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.account_circle,
                        size: 16, color: AppColors.deepPurple),
                  ),
                  const Spacer(),
                  const Icon(Icons.access_time, size: 16,
                      color: AppColors.secondaryText),
                ],
              ),
            ),
            const SizedBox(height: 14),
            // Recipient
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppColors.primaryViolet.withValues(alpha: 0.10),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.person, size: 16,
                        color: AppColors.primaryViolet),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Alex Rivera',
                            style: TextStyle(
                                color: AppColors.text,
                                fontWeight: FontWeight.w600,
                                fontSize: 13)),
                        Text('alex.rivera@upi',
                            style: TextStyle(
                                color: AppColors.secondaryText, fontSize: 11)),
                      ],
                    ),
                  ),
                  const Icon(Icons.send, size: 18, color: AppColors.accentLavender),
                ],
              ),
            ),
            const SizedBox(height: 18),
            // Amount
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('₹', style: TextStyle(
                      color: AppColors.secondaryText, fontSize: 16,
                      fontWeight: FontWeight.w500)),
                  const SizedBox(width: 2),
                  Flexible(
                    child: const Text('2,500.00', style: TextStyle(
                      color: AppColors.text, fontSize: 34,
                      fontWeight: FontWeight.w800, letterSpacing: -1),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text('UPI payment',
                  style: TextStyle(color: AppColors.secondaryText, fontSize: 12)),
            ),
            const SizedBox(height: 16),
            // Pay button
            Padding(
              padding: const EdgeInsets.all(16),
              child: ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.deepPurple,
                  foregroundColor: AppColors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text('Pay now',
                    style: TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 15)),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

  BoxDecoration _pill() {
    return BoxDecoration(
      color: AppColors.secondaryText.withValues(alpha: 0.35),
      borderRadius: BorderRadius.circular(2),
    );
  }
}

/// A small floating security symbol.
class _FloatingSymbol extends StatelessWidget {
  const _FloatingSymbol({
    required this.icon,
    required this.size,
    required this.color,
  });

  final IconData icon;
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size + 12,
      height: size + 12,
      decoration: BoxDecoration(
        color: AppColors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.30),
            blurRadius: 12,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Center(
        child: Icon(icon, size: size, color: color),
      ),
    );
  }
}
