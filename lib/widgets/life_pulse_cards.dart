import 'package:material_ui/material_ui.dart';
import '../core/data/hub_store.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/life_insights.dart';

/// Compact curvy Life Pulse Score (0-100) aggregating all 4 pillars.
class LifePulseCard extends StatelessWidget {
  const LifePulseCard({
    super.key,
    required this.store,
    required this.onTapPillar,
  });

  final HubStore store;
  final void Function(int moduleIndex) onTapPillar;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final res = LifePulseEngine.compute(store);
    final accent = res.score >= 75
        ? p.tealAccent
        : res.score >= 50
            ? p.primaryAccent
            : p.warning;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: 0.16),
            p.cardBg,
            p.cardBg,
          ],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accent.withValues(alpha: 0.16),
                  border: Border.all(color: accent, width: 2.2),
                ),
                alignment: Alignment.center,
                child: Text(
                  '${res.score}',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                    color: accent,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          store.tr('مؤشر الحياة', 'Life Pulse'),
                          style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: p.textPrimary),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            res.label,
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: accent),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      res.reason,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _PillarPill(
                label: store.tr('عادات', 'Habits'),
                score: res.habitsScore,
                color: p.primaryAccent,
                onTap: () => onTapPillar(2),
              ),
              const SizedBox(width: 6),
              _PillarPill(
                label: store.tr('مهام', 'Tasks'),
                score: res.tasksScore,
                color: p.tealAccent,
                onTap: () => onTapPillar(1),
              ),
              const SizedBox(width: 6),
              _PillarPill(
                label: store.tr('تعلم', 'Learn'),
                score: res.learningScore,
                color: p.warning,
                onTap: () => onTapPillar(4),
              ),
              const SizedBox(width: 6),
              _PillarPill(
                label: store.tr('مال', 'Money'),
                score: res.financeScore,
                color: p.tealAccent,
                onTap: () => onTapPillar(3),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _PillarPill extends StatelessWidget {
  const _PillarPill({
    required this.label,
    required this.score,
    required this.color,
    required this.onTap,
  });

  final String label;
  final int score;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
          decoration: BoxDecoration(
            color: p.cardElevated.withValues(alpha: 0.7),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: p.divider),
          ),
          child: Column(
            children: [
              Text(
                '$score%',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800, color: color),
              ),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 10, color: p.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Time-aware Morning Brief / Evening Wind-down card.
class DailyBriefCard extends StatelessWidget {
  const DailyBriefCard({
    super.key,
    required this.store,
    required this.onOpenTasks,
    required this.onOpenLearning,
  });

  final HubStore store;
  final VoidCallback onOpenTasks;
  final VoidCallback onOpenLearning;

  Future<void> _showReflectionDialog(BuildContext context) async {
    final ctrl = TextEditingController();
    final today = DateTime.now();
    final dateStr = '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(store.tr('تدوينة المساء', 'Evening Reflection')),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: store.tr('ما أهم إنجاز أو درس اليوم؟', 'One win or lesson from today...'),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(store.tr('إلغاء', 'Cancel'))),
          FilledButton(
            onPressed: () {
              if (ctrl.text.trim().isNotEmpty) {
                store.addNote(
                  title: store.tr('مراجعة مسائية • $dateStr', 'Evening Review • $dateStr'),
                  content: ctrl.text.trim(),
                );
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(store.tr('تم حفظ المراجعة في الملاحظات', 'Saved to Notes'))),
                  );
                }
              }
              Navigator.pop(ctx);
            },
            child: Text(store.tr('حفظ', 'Save')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final brief = DailyBriefBuilder.build(store);
    final accent = brief.isMorning ? p.warning : p.primaryAccent;

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    brief.isMorning ? Icons.wb_sunny_rounded : Icons.nightlight_round,
                    size: 18,
                    color: accent,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        brief.title,
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: p.textPrimary),
                      ),
                      Text(
                        brief.subtitle,
                        style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                      ),
                    ],
                  ),
                ),
                if (!brief.isMorning)
                  FilledButton.tonal(
                    onPressed: () => _showReflectionDialog(context),
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      minimumSize: Size.zero,
                    ),
                    child: Text(store.tr('تدوين', 'Reflect'), style: const TextStyle(fontSize: 11.5)),
                  )
                else
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: store.tr('التعلم', 'Learning'),
                    icon: Icon(Icons.school_rounded, size: 18, color: p.tealAccent),
                    onPressed: onOpenLearning,
                  ),
              ],
            ),
            if (brief.isMorning && brief.topTasks.isNotEmpty) ...[
              const SizedBox(height: 10),
              ...brief.topTasks.map((t) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: InkWell(
                      onTap: onOpenTasks,
                      borderRadius: BorderRadius.circular(8),
                      child: Row(
                        children: [
                          Icon(Icons.circle_outlined, size: 13, color: p.tealAccent),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              t.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12.5, color: p.textPrimary, fontWeight: FontWeight.w500),
                            ),
                          ),
                        ],
                      ),
                    ),
                  )),
            ] else if (!brief.isMorning) ...[
              const SizedBox(height: 8),
              Text(
                brief.eveningPrompt,
                style: TextStyle(fontSize: 12, color: p.textSecondary, fontStyle: FontStyle.italic),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Compact local-only Smart Insights card.
class SmartInsightsCard extends StatelessWidget {
  const SmartInsightsCard({super.key, required this.store});
  final HubStore store;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final insights = SmartInsightsEngine.generate(store);
    if (insights.isEmpty) return const SizedBox.shrink();

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.auto_awesome_rounded, size: 16, color: p.tealAccent),
                const SizedBox(width: 6),
                Text(
                  store.tr('رؤى ذكية محلية', 'Smart Insights'),
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: p.textSecondary),
                ),
              ],
            ),
            const SizedBox(height: 8),
            ...insights.map((ins) {
              final color = switch (ins.kind) {
                'positive' => p.tealAccent,
                'warning' => p.warning,
                _ => p.primaryAccent,
              };
              final icon = switch (ins.kind) {
                'positive' => Icons.trending_up_rounded,
                'warning' => Icons.warning_amber_rounded,
                _ => Icons.lightbulb_outline_rounded,
              };
              return Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(icon, size: 16, color: color),
                    const SizedBox(width: 8),
                    Expanded(
                      child: RichText(
                        text: TextSpan(
                          style: TextStyle(fontSize: 12, color: p.textSecondary, height: 1.35),
                          children: [
                            TextSpan(
                              text: '${ins.title}: ',
                              style: TextStyle(fontWeight: FontWeight.w700, color: p.textPrimary),
                            ),
                            TextSpan(text: ins.body),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
