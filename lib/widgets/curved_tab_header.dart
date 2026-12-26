import 'package:material_ui/material_ui.dart';
import '../core/theme/app_theme.dart';

/// Curved layered-arc top banner header inspired by the user's reference screenshot.
/// Adapts smoothly to all 5 Do7a Hub themes while keeping the signature sweeping arc bottom.
class CurvedTabHeader extends StatelessWidget {
  const CurvedTabHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.onOpenMenu,
    this.actions = const [],
    this.bottom,
  });

  final String title;
  final String subtitle;
  final VoidCallback? onOpenMenu;
  final List<Widget> actions;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final topPad = MediaQuery.of(context).padding.top;

    return CustomPaint(
      painter: _CurvedBannerPainter(
        baseStart: p.isLight ? const Color(0xFF065F46) : Color.lerp(p.tealAccent, const Color(0xFF022C22), 0.72)!,
        baseEnd: p.isLight ? const Color(0xFF047857) : Color.lerp(p.tealAccent, const Color(0xFF064E3B), 0.62)!,
        accentSwoosh: p.tealAccent.withValues(alpha: p.isLight ? 0.24 : 0.22),
        secondarySwoosh: p.primaryAccent.withValues(alpha: p.isLight ? 0.14 : 0.18),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(16, topPad + 10, 16, bottom != null ? 14 : 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                if (onOpenMenu != null)
                  IconButton(
                    onPressed: onOpenMenu,
                    icon: const Icon(Icons.menu_rounded, color: Colors.white),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                const Spacer(),
                ...actions.map(
                  (w) => Padding(
                    padding: const EdgeInsetsDirectional.only(start: 6),
                    child: IconTheme(
                      data: const IconThemeData(color: Colors.white),
                      child: w,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
                  height: 1.15,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                subtitle,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.86),
                  fontSize: 13.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            if (bottom != null) ...[
              const SizedBox(height: 14),
              bottom!,
            ],
          ],
        ),
      ),
    );
  }
}

class _CurvedBannerPainter extends CustomPainter {
  const _CurvedBannerPainter({
    required this.baseStart,
    required this.baseEnd,
    required this.accentSwoosh,
    required this.secondarySwoosh,
  });

  final Color baseStart;
  final Color baseEnd;
  final Color accentSwoosh;
  final Color secondarySwoosh;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    // Gentle convex sweeping bottom curve (matches reference screenshot).
    final clipPath = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h - 22)
      ..quadraticBezierTo(w * 0.5, h + 16, 0, h - 18)
      ..close();

    canvas.save();
    canvas.clipPath(clipPath);

    final bgPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [baseStart, baseEnd],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), bgPaint);

    // Left overlapping organic arc.
    final leftArc = Path()
      ..moveTo(-w * 0.1, h)
      ..lineTo(-w * 0.1, 0)
      ..lineTo(w * 0.24, 0)
      ..quadraticBezierTo(w * 0.42, h * 0.55, w * 0.14, h * 1.15)
      ..close();
    canvas.drawPath(leftArc, Paint()..color = accentSwoosh);

    // Right overlapping translucent swoosh.
    final rightArc = Path()
      ..moveTo(w * 0.58, 0)
      ..lineTo(w * 1.1, 0)
      ..lineTo(w * 1.1, h * 1.1)
      ..lineTo(w * 0.72, h * 1.1)
      ..quadraticBezierTo(w * 0.52, h * 0.45, w * 0.58, 0)
      ..close();
    canvas.drawPath(rightArc, Paint()..color = secondarySwoosh);

    // Subtle soft highlight circle on upper-right.
    canvas.drawCircle(
      Offset(w * 0.88, h * 0.12),
      h * 0.75,
      Paint()..color = Colors.white.withValues(alpha: 0.05),
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CurvedBannerPainter oldDelegate) =>
      oldDelegate.baseStart != baseStart ||
      oldDelegate.baseEnd != baseEnd ||
      oldDelegate.accentSwoosh != accentSwoosh;
}
