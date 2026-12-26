import 'package:material_ui/material_ui.dart';
import '../core/theme/app_theme.dart';

/// Sleek compact curved layered-arc top banner header.
/// Menu button, title, and actions sit cleanly on a single row so the header
/// never wastes vertical screen space.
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
        baseStart: p.isLight
            ? const Color(0xFF065F46)
            : Color.lerp(p.tealAccent, const Color(0xFF022C22), 0.72)!,
        baseEnd: p.isLight
            ? const Color(0xFF047857)
            : Color.lerp(p.tealAccent, const Color(0xFF064E3B), 0.62)!,
        accentSwoosh: p.tealAccent.withValues(alpha: p.isLight ? 0.24 : 0.22),
        secondarySwoosh: p.primaryAccent.withValues(alpha: p.isLight ? 0.14 : 0.18),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(12, topPad + 6, 12, bottom != null ? 10 : 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                if (onOpenMenu != null) ...[
                  IconButton(
                    onPressed: onOpenMenu,
                    visualDensity: VisualDensity.compact,
                    icon: const Icon(Icons.menu_rounded, color: Colors.white, size: 22),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.white.withValues(alpha: 0.12),
                      padding: const EdgeInsets.all(8),
                      minimumSize: const Size(36, 36),
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.1,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.82),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                ...actions.map(
                  (w) => Padding(
                    padding: const EdgeInsetsDirectional.only(start: 4),
                    child: IconTheme(
                      data: const IconThemeData(color: Colors.white, size: 20),
                      child: w,
                    ),
                  ),
                ),
              ],
            ),
            ),
            if (bottom != null) ...[
              const SizedBox(height: 6),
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

    final clipPath = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, h - 12)
      ..quadraticBezierTo(w * 0.5, h + 10, 0, h - 10)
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

    final leftArc = Path()
      ..moveTo(-w * 0.08, h)
      ..lineTo(-w * 0.08, 0)
      ..lineTo(w * 0.24, 0)
      ..quadraticBezierTo(w * 0.38, h * 0.55, w * 0.14, h * 1.15)
      ..close();
    canvas.drawPath(leftArc, Paint()..color = accentSwoosh);

    final rightArc = Path()
      ..moveTo(w * 0.60, 0)
      ..lineTo(w * 1.08, 0)
      ..lineTo(w * 1.08, h * 1.1)
      ..lineTo(w * 0.74, h * 1.1)
      ..quadraticBezierTo(w * 0.54, h * 0.45, w * 0.60, 0)
      ..close();
    canvas.drawPath(rightArc, Paint()..color = secondarySwoosh);

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _CurvedBannerPainter oldDelegate) =>
      oldDelegate.baseStart != baseStart ||
      oldDelegate.baseEnd != baseEnd ||
      oldDelegate.accentSwoosh != accentSwoosh;
}
