import 'dart:math';
import 'package:material_ui/material_ui.dart';

/// Pure Flutter celebratory confetti overlay (zero external dependencies).
void showConfettiOverlay(BuildContext context) {
  final overlay = Overlay.maybeOf(context);
  if (overlay == null) return;
  late OverlayEntry entry;
  entry = OverlayEntry(
    builder: (ctx) => _ConfettiBurst(onDone: () {
      if (entry.mounted) entry.remove();
    }),
  );
  overlay.insert(entry);
}

class _ConfettiBurst extends StatefulWidget {
  const _ConfettiBurst({required this.onDone});
  final VoidCallback onDone;

  @override
  State<_ConfettiBurst> createState() => _ConfettiBurstState();
}

class _ConfettiBurstState extends State<_ConfettiBurst> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );
  late final List<_Particle> _particles = _generate();

  List<_Particle> _generate() {
    final rng = Random();
    const colors = [
      Color(0xFF2DD4BF),
      Color(0xFF60A5FA),
      Color(0xFFFBBF24),
      Color(0xFFF472B6),
      Color(0xFF34D399),
      Color(0xFFA78BFA),
    ];
    return List.generate(42, (i) {
      return _Particle(
        x: 0.15 + rng.nextDouble() * 0.70,
        vx: (rng.nextDouble() - 0.5) * 0.35,
        vy: 0.45 + rng.nextDouble() * 0.65,
        size: 5 + rng.nextDouble() * 6,
        color: colors[i % colors.length],
        spin: (rng.nextDouble() - 0.5) * 6,
      );
    });
  }

  @override
  void initState() {
    super.initState();
    _ctrl.addStatusListener((s) {
      if (s == AnimationStatus.completed) widget.onDone();
    });
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, _) => CustomPaint(
          size: Size.infinite,
          painter: _ConfettiPainter(particles: _particles, t: _ctrl.value),
        ),
      ),
    );
  }
}

class _Particle {
  const _Particle({
    required this.x,
    required this.vx,
    required this.vy,
    required this.size,
    required this.color,
    required this.spin,
  });

  final double x;
  final double vx;
  final double vy;
  final double size;
  final Color color;
  final double spin;
}

class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter({required this.particles, required this.t});
  final List<_Particle> particles;
  final double t;

  @override
  void paint(Canvas canvas, Size size) {
    final fade = (1.0 - t).clamp(0.0, 1.0);
    for (final p in particles) {
      final px = (p.x + p.vx * t) * size.width;
      final py = (0.08 + p.vy * t * t * 0.9) * size.height;
      final paint = Paint()..color = p.color.withValues(alpha: fade);
      canvas.save();
      canvas.translate(px, py);
      canvas.rotate(p.spin * t);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.6),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _ConfettiPainter old) => old.t != t;
}
