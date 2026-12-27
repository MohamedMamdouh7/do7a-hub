import 'package:material_ui/material_ui.dart';
import '../core/data/hub_store.dart';
import '../core/theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/curved_tab_header.dart';
import '../widgets/search_and_review.dart';

/// Embeddable Habits dashboard body (used inside Tasks → Habits 3-tab switcher).
class HabitsTabBody extends StatelessWidget {
  const HabitsTabBody({
    super.key,
    required this.store,
    required this.onOpenSettings,
  });

  final HubStore store;
  final VoidCallback onOpenSettings;

  Future<void> _syncNow(BuildContext context) async {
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

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final hab = store.habits360Summary;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 172),
      children: [
        if (hab == null) ...[
          EmptyStateCard(
            icon: Icons.track_changes_rounded,
            title: store.tr('بانتظار بيانات العادات', 'Waiting for Habits data'),
            subtitle: store.tr(
              'اربط مجلد Do7aHubSync من الإعدادات لقراءة habits360_summary.json تلقائياً.',
              'Link Do7aHubSync in Settings to read habits360_summary.json automatically.',
            ),
            actionLabel: store.safFolderLinked
                ? store.tr('مزامنة الآن', 'Sync Now')
                : store.tr('إعداد مجلد المزامنة', 'Link Sync Folder'),
            onAction: store.safFolderLinked ? () => _syncNow(context) : onOpenSettings,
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
          Container(
            padding: const EdgeInsets.all(20),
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
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                        decoration: BoxDecoration(
                          color: p.primaryAccent.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          hab.date,
                          style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.primaryAccent),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        store.tr('إنجاز اليوم', "Today's Completion"),
                        style: TextStyle(fontSize: 12.5, color: p.textSecondary),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${hab.doneToday} / ${hab.totalHabits}',
                        style: TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          color: p.textPrimary,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.local_fire_department_rounded, color: Colors.orangeAccent, size: 17),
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
                  size: 92,
                  strokeWidth: 9,
                  color: p.tealAccent,
                  child: Text(
                    '${hab.completionPct}%',
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      color: p.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.tonalIcon(
                  icon: const Icon(Icons.sync_rounded, size: 16),
                  label: Text(store.tr('مزامنة', 'Sync')),
                  onPressed: () => _syncNow(context),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.open_in_new_rounded, size: 16),
                  label: Text(store.tr('فتح Habits360', 'Open Habits360')),
                  onPressed: () async {
                    final ok = await store.launchSiblingApp('habits360');
                    if (!ok && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(store.tr('اضبط اسم حزمة Habits360 من الإعدادات', 'Configure Habits360 package in Settings'))),
                      );
                    }
                  },
                ),
              ),
            ],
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
        ],
      ],
    );
  }
}

/// Standalone HabitsScreen wrapper (preserved if navigated to directly).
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
    return Scaffold(
      body: Column(
        children: [
          CurvedTabHeader(
            title: store.tr('العادات', 'Habits'),
            subtitle: store.tr('متابعة عاداتك اليومية', 'Daily habit progress'),
            onOpenMenu: onOpenMenu,
          ),
          Expanded(
            child: HabitsTabBody(store: store, onOpenSettings: onOpenSettings),
          ),
        ],
      ),
    );
  }
}
