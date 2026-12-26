import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/money.dart';

class CategorySlice {
  const CategorySlice({required this.label, required this.amountMinor, required this.color});
  final String label;
  final int amountMinor;
  final Color color;
}

/// Interactive-style Donut chart for expense breakdown by category (pure CustomPainter, zero extra deps).
class ExpenseDonutChart extends StatelessWidget {
  const ExpenseDonutChart({
    super.key,
    required this.slices,
    required this.currency,
    required this.privacyHidden,
    required this.isAr,
  });

  final List<CategorySlice> slices;
  final String currency;
  final bool privacyHidden;
  final bool isAr;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final total = slices.fold<int>(0, (s, e) => s + e.amountMinor);
    if (slices.isEmpty || total <= 0) {
      return Card(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Text(
            isAr ? 'لا توجد مصروفات لهذا الشهر بعد لرسم المخطط.' : 'No expenses this month yet to plot.',
            style: TextStyle(color: p.textSecondary, fontSize: 13),
          ),
        ),
      );
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isAr ? 'توزيع المصروفات حسب الفئة' : 'Expense Breakdown by Category',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: p.textPrimary),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                SizedBox(
                  width: 112,
                  height: 112,
                  child: CustomPaint(
                    painter: _DonutPainter(slices: slices, total: total, trackColor: p.divider),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            isAr ? 'الإجمالي' : 'Total',
                            style: TextStyle(fontSize: 10, color: p.textMuted),
                          ),
                          Text(
                            privacyHidden ? '•••' : '${(total / 100).round()}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: p.textPrimary,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    children: slices.take(5).map((s) {
                      final pct = Money.percentMinor(s.amountMinor, total);
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 7),
                        child: Row(
                          children: [
                            Container(
                              width: 10,
                              height: 10,
                              decoration: BoxDecoration(color: s.color, borderRadius: BorderRadius.circular(3)),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                s.label,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12, color: p.textPrimary),
                              ),
                            ),
                            Text(
                              '$pct%',
                              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.textSecondary),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DonutPainter extends CustomPainter {
  _DonutPainter({required this.slices, required this.total, required this.trackColor});
  final List<CategorySlice> slices;
  final int total;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - 18) / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14,
    );

    var start = -math.pi / 2;
    for (final s in slices) {
      final sweep = (s.amountMinor / total) * 2 * math.pi;
      canvas.drawArc(
        rect,
        start,
        sweep,
        false,
        Paint()
          ..color = s.color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 14
          ..strokeCap = StrokeCap.butt,
      );
      start += sweep;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutPainter oldDelegate) =>
      oldDelegate.total != total || oldDelegate.slices.length != slices.length;
}
