import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'app_theme.dart';

/// Atmospheric Starry Night backdrop with stars, crescent glow, and layered
/// mountain silhouettes inspired by Habit360-Personal.
class StarryNightHeader extends StatelessWidget {
  const StarryNightHeader({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(18, 16, 18, 22),
    this.borderRadius = const BorderRadius.vertical(bottom: Radius.circular(28)),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadiusGeometry borderRadius;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return ClipRRect(
      borderRadius: borderRadius,
      child: CustomPaint(
        painter: _StarrySkyPainter(palette: p),
        child: Container(
          width: double.infinity,
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}

class _StarrySkyPainter extends CustomPainter {
  const _StarrySkyPainter({required this.palette});

  final AppPalette palette;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [palette.skyTop, palette.skyBottom],
      ).createShader(rect);
    canvas.drawRect(rect, bgPaint);

    // Subtle stars (deterministic seed so no flicker on rebuild).
    final rng = math.Random(707);
    final starPaint = Paint()..style = PaintingStyle.fill;
    for (var i = 0; i < 48; i++) {
      final x = rng.nextDouble() * size.width;
      final y = rng.nextDouble() * (size.height * 0.72);
      final r = rng.nextDouble() * 1.45 + 0.35;
      final alpha = 0.22 + rng.nextDouble() * 0.58;
      starPaint.color = Colors.white.withValues(alpha: alpha);
      canvas.drawCircle(Offset(x, y), r, starPaint);
    }

    // Soft teal/indigo aurora glow behind crescent side.
    final glowCenter = Offset(size.width * 0.84, size.height * 0.22);
    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          palette.tealAccent.withValues(alpha: 0.20),
          palette.primaryAccent.withValues(alpha: 0.08),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: glowCenter, radius: size.height * 0.65));
    canvas.drawCircle(glowCenter, size.height * 0.65, glowPaint);

    // Far mountain ridge.
    final farPath = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.74)
      ..quadraticBezierTo(size.width * 0.18, size.height * 0.56, size.width * 0.38, size.height * 0.73)
      ..quadraticBezierTo(size.width * 0.62, size.height * 0.50, size.width * 0.82, size.height * 0.70)
      ..quadraticBezierTo(size.width * 0.93, size.height * 0.62, size.width, size.height * 0.72)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(farPath, Paint()..color = palette.mountainFar.withValues(alpha: 0.55));

    // Near mountain ridge fading cleanly into bottom edge.
    final nearPath = Path()
      ..moveTo(0, size.height)
      ..lineTo(0, size.height * 0.84)
      ..quadraticBezierTo(size.width * 0.25, size.height * 0.72, size.width * 0.52, size.height * 0.86)
      ..quadraticBezierTo(size.width * 0.78, size.height * 0.74, size.width, size.height * 0.85)
      ..lineTo(size.width, size.height)
      ..close();
    canvas.drawPath(
      nearPath,
      Paint()..color = palette.mountainNear.withValues(alpha: palette.isLight ? 0.22 : 0.60),
    );
  }

  @override
  bool shouldRepaint(covariant _StarrySkyPainter oldDelegate) =>
      oldDelegate.palette.skyTop != palette.skyTop ||
      oldDelegate.palette.skyBottom != palette.skyBottom ||
      oldDelegate.palette.tealAccent != palette.tealAccent;
}
