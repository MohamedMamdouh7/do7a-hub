import 'package:material_ui/material_ui.dart';
import '../core/data/hub_store.dart';
import '../core/theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/curved_tab_header.dart';
import '../widgets/search_and_review.dart';

/// Read-only Habits dashboard powered strictly by `habits360_summary.json`
/// synced from Habits360 via `Do7aHubSync/` (0 KB offline).
class HabitsScreen extends StatelessWidget {
  const HabitsScreen({
    super.key,
    required this.store,
    required this.onOpenMenu,
    required this.onOpenSettings,
  });

  final HubStore store;
  final VoidCallback onOpenMenu;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final hab = store.habits360Summary;

    Future<void> syncNow() async {
      final res = await store.syncFromSafFolder();
      if (!context.mounted) return;
      final msg = !store.safFolderLinked
          ? store.tr('اختر مجلد Do7aHubSync من الإعدادات أولاً', 'Pick Do7aHubSync folder in Settings first')
          : store.tr(
              'تم الفحص • محدث: ${res.updated} • بدون تغيير: ${res.unchanged}',
              'Synced • updated: ${res.updated} • unchanged: ${res.unchanged}',
            );
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
    }

    return Scaffold(
      body: Column(
        children: [
          CurvedTabHeader(
            title: store.tr('العادات', 'Habits'),
            subtitle: store.tr('متابعة عاداتك اليومية', 'Daily habit progress'),
            onOpenMenu: onOpenMenu,
            actions: [
              IconButton(
                tooltip: store.tr('فتح Habits360', 'Open Habits360'),
                onPressed: () async {
                  final ok = await store.launchSiblingApp('habits360');
                  if (!ok && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(store.tr('اضبط اسم حزمة Habits360 من الإعدادات', 'Configure Habits360 package in Settings'))),
                    );
                  }
                },
                style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.12)),
                icon: const Icon(Icons.open_in_new_rounded),
              ),
              IconButton(
                tooltip: store.tr('مزامنة الآن', 'Sync Now'),
                onPressed: syncNow,
                style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.12)),
                icon: const Icon(Icons.sync_rounded),
              ),
            ],
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 115),
              children: [
          if (hab == null) ...[
            EmptyStateCard(
              icon: Icons.track_changes_rounded,
              title: store.tr('بانتظار بيانات Habits360', 'Waiting for Habits360'),
              subtitle: store.tr(
                'هذا التاب للعرض فقط ويقرأ تلقائياً ملف habits360_summary.json من مجلد Do7aHubSync.',
                'This tab is read-only and reads habits360_summary.json automatically from Do7aHubSync.',
              ),
              actionLabel: store.safFolderLinked
                  ? store.tr('مزامنة الآن', 'Sync Now')
                  : store.tr('إعداد مجلد المزامنة', 'Link Sync Folder'),
              onAction: store.safFolderLinked ? syncNow : onOpenSettings,
            ),
            const SizedBox(height: 12),
            Center(
              child: TextButton.icon(
                onPressed: store.loadSampleExternalSummaries,
                icon: const Icon(Icons.visibility_rounded, size: 16),
                label: Text(store.tr('معاينة ببيانات تجريبية', 'Preview with sample data')),
              ),
            ),
          ] else ...[
            // Curvy Completion Ring Hero Card
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    p.primaryAccent.withValues(alpha: 0.24),
                    p.cardBg,
                    p.tealAccent.withValues(alpha: 0.14),
                  ],
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: p.primaryAccent.withValues(alpha: 0.35)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: p.primaryAccent.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.lock_outline_rounded, size: 13, color: p.primaryAccent),
                              const SizedBox(width: 4),
                              Text(
                                'Habits360 • ${hab.date}',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.primaryAccent),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          store.tr('إنجاز اليوم', 'Today\'s Completion'),
                          style: TextStyle(fontSize: 13, color: p.textSecondary),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${hab.doneToday} / ${hab.totalHabits}',
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                            color: p.textPrimary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(Icons.local_fire_department_rounded, color: Colors.orangeAccent, size: 18),
                            const SizedBox(width: 4),
                            Text(
                              '${store.tr('أعلى سلسلة', 'Best streak')}: ${hab.bestStreak} ${store.tr('يوم', 'days')}',
                              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.textSecondary),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  ProgressRing(
                    progress: (hab.completionPct / 100.0).clamp(0.0, 1.0),
                    size: 98,
                    strokeWidth: 9,
                    color: p.tealAccent,
                    child: Text(
                      '${hab.completionPct}%',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: p.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: MetricTile(
                    label: store.tr('مكتمل اليوم', 'Done Today'),
                    value: '${hab.doneToday}',
                    icon: Icons.check_circle_rounded,
                    accent: p.tealAccent,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: MetricTile(
                    label: store.tr('تجميد / تخطي', 'Freeze / Skip'),
                    value: '${hab.skippedToday}',
                    icon: Icons.ac_unit_rounded,
                    accent: p.warning,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: MetricTile(
                    label: store.tr('إجمالي العادات', 'Total Habits'),
                    value: '${hab.totalHabits}',
                    icon: Icons.format_list_bulleted_rounded,
                    accent: p.primaryAccent,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: MetricTile(
                    label: store.tr('أعلى Streak', 'Best Streak'),
                    value: '${hab.bestStreak}d',
                    icon: Icons.local_fire_department_rounded,
                    accent: Colors.orangeAccent,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SnapshotTrendCard(
              title: store.tr('تطور نسبة الإنجاز', 'Completion % Trend'),
              snapshots: store.snapshots,
              valueSelector: (s) => s.habitsCompletionPct,
              color: p.primaryAccent,
              unit: '%',
            ),
            const SizedBox(height: 10),
            Card(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: BorderSide(color: p.divider),
              ),
              child: ListTile(
                leading: Icon(Icons.verified_outlined, color: p.primaryAccent),
                title: Text(
                  store.tr('مصدر البيانات: habits360_summary.json', 'Source: habits360_summary.json'),
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.textPrimary),
                ),
                subtitle: Text(
                  'Hash: ${hab.hash.substring(0, 12)} • ${hab.updatedAt.length >= 16 ? hab.updatedAt.substring(0, 16).replaceAll('T', ' ') : hab.updatedAt}',
                  style: TextStyle(fontSize: 11, color: p.textMuted),
                ),
              ),
            ),
          ],
        ],
      ),
          ),
        ],
      ),
    );
  }
}
