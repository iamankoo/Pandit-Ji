import 'package:flutter/material.dart';

import '../core/i18n.dart';
import 'theme.dart';

/// The zodiac wheel from the app icon.
class ZodiacWheel extends StatelessWidget {
  const ZodiacWheel({super.key, required this.size});

  final double size;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: DecoratedBox(
      decoration: const BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [BoxShadow(color: Color(0x55E8993A), blurRadius: 32)],
      ),
      child: Image.asset('assets/brand/wheel.png', width: size, height: size),
    ),
  );
}

/// The wheel, the name and the line under it, as on the splash artwork.
class BrandHeading extends StatelessWidget {
  const BrandHeading({super.key, this.wheel = 168});

  final double wheel;

  @override
  Widget build(BuildContext context) {
    final strings = context.strings;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ZodiacWheel(size: wheel),
        const SizedBox(height: 20),
        Semantics(
          header: true,
          child: Text(
            strings.t('app.name'),
            style: Brand.serif.copyWith(fontSize: 40),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          strings.t('home.slogan').toUpperCase(),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Brand.goldLight,
            fontSize: 12,
            letterSpacing: tracking(
              strings.locale.materialLocale.languageCode,
              3,
            ),
          ),
        ),
      ],
    );
  }
}

/// A starry sky with the gold clouds from the splash artwork along the bottom.
class NightSky extends StatelessWidget {
  const NightSky({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      const CustomPaint(painter: _Stars()),
      Align(
        alignment: Alignment.bottomCenter,
        child: ExcludeSemantics(
          child: Image.asset(
            'assets/brand/clouds.png',
            width: double.infinity,
            fit: BoxFit.fitWidth,
            opacity: const AlwaysStoppedAnimation(0.55),
          ),
        ),
      ),
      child,
    ],
  );
}

class _Stars extends CustomPainter {
  const _Stars();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = Brand.goldLight.withValues(alpha: 0.45);
    // A fixed scatter, so the sky does not change between frames.
    for (var i = 1; i <= 70; i++) {
      final x = (i * 0.6180339887) % 1 * size.width;
      final y = (i * 0.7548776662) % 1 * size.height;
      canvas.drawCircle(Offset(x, y), i % 9 == 0 ? 1.6 : 0.8, paint);
    }
  }

  @override
  bool shouldRepaint(_Stars old) => false;
}
