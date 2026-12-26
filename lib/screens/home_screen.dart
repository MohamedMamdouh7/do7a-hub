import 'package:material_ui/material_ui.dart';
import '../core/data/hub_store.dart';
import '../core/theme/app_theme.dart';
import '../core/theme/starry_night_bg.dart';
import '../core/utils/finance_engine.dart';
import '../core/utils/money.dart';
import '../core/utils/progress_stats.dart';
import '../widgets/common.dart';
import '../widgets/connected_apps_card.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.store,
    required this.onNavigateIndex,
    required this.onOpenTimer,
    required this.onOpenMenu,
  });

  final HubStore store;
  final void Function(int moduleIndex) onNavigateIndex;
  final VoidCallback onOpenTimer;
  final VoidCallback onOpenMenu;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final isAr = store.isAr;
    final today = DateUtil.todayISO();
    final month = DateUtil.currentMonthISO();

    final stats = ProgressStats.compute(
      tasks: store.tasks,
      habitLogs: store.habitLogs,
      sessions: store.studySessions,
      workouts: store.workouts,
      totalHabits: store.habits.length,
      isAr: isAr,
    );

    final finance = FinanceEngine.computeMonthSummary(
      month,
      store.transactions,
      store.recurringRules,
      store.recurringOverrides,
    );

    final todayTasks = store.tasks.where((t) => !t.completed && (t.dueDate.isEmpty || t.dueDate.compareTo(today) <= 0)).toList();
    final dueCards = store.flashcards.where((c) => c.nextReviewDate.compareTo(today) <= 0).length;
    final pinnedNotes = store.notes.where((n) => n.pinnedToDashboard).take(2).toList();

    final hour = DateTime.now().hour;
    final greeting = isAr
        ? (hour < 12 ? 'صباح الخير' : hour < 18 ? 'مساء الخير' : 'مساء الهدوء')
        : (hour < 12 ? 'Good morning' : hour < 18 ? 'Good afternoon' : 'Good evening');

    final maxScore = stats.weeklySeries.fold<int>(1, (m, e) => e.score > m ? e.score : m);

    return ListView(
      padding: const EdgeInsets.only(bottom: 100),
      children: [
        StarryNightHeader(
          padding: EdgeInsets.fromLTRB(18, MediaQuery.of(context).padding.top + 12, 18, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: onOpenMenu,
                    icon: const Icon(Icons.menu_rounded, color: Colors.white),
                    style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.10)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Do7a Hub',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 18,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: onOpenTimer,
                    tooltip: store.tr('مؤقت التركيز', 'Focus Timer'),
                    icon: const Icon(Icons.timer_outlined, color: Colors.white),
                    style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.10)),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    onPressed: store.togglePrivacy,
                    tooltip: store.tr('وضع الخصوصية', 'Privacy Mode'),
                    icon: Icon(
                      store.privacyMode ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                      color: Colors.white,
                    ),
                    style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.10)),
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    onPressed: store.toggleLanguage,
                    tooltip: 'AR / EN',
                    icon: Text(
                      isAr ? 'EN' : 'ع',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                    style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.10)),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          greeting,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isAr
                              ? '${todayTasks.length} مهام متبقية • $dueCards بطاقات مراجعة'
                              : '${todayTasks.length} tasks left • $dueCards cards due',
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.78), fontSize: 13),
                        ),
                        const SizedBox(height: 14),
                        // Level / XP bar
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: p.tealAccent.withValues(alpha: 0.22),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: p.tealAccent.withValues(alpha: 0.5)),
                              ),
                              child: Text(
                                'LVL ${stats.level}',
                                style: TextStyle(
                                  color: p.tealAccent,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: Colors.orange.withValues(alpha: 0.20),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  const Icon(Icons.local_fire_department_rounded, size: 13, color: Colors.orangeAccent),
                                  const SizedBox(width: 3),
                                  Text(
                                    '${stats.streakDays}d',
                                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 11),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: stats.xpInLevel / stats.xpPerLevel,
                            minHeight: 6,
                            backgroundColor: Colors.white.withValues(alpha: 0.16),
                            valueColor: AlwaysStoppedAnimation(p.tealAccent),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  ProgressRing(
                    progress: stats.todayScorePct / 100.0,
                    size: 76,
                    strokeWidth: 7,
                    color: p.tealAccent,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '${stats.todayScorePct}%',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16),
                        ),
                        Text(
                          store.tr('اليوم', 'Today'),
                          style: TextStyle(color: Colors.white.withValues(alpha: 0.72), fontSize: 10),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (store.isEmptyData) ...[
                EmptyStateCard(
                  icon: Icons.rocket_launch_rounded,
                  title: store.tr('مرحباً بك في Do7a Hub', 'Welcome to Do7a Hub'),
                  subtitle: store.tr(
                    'مساحة عملك الشخصية المحلية بالكامل. ابدأ بإضافة بياناتك أو حمّل بيانات تجريبية لاستكشاف جميع الأقسام التسعة.',
                    'Your local-first personal life OS. Start adding your data or load sample data to explore all 9 modules.',
                  ),
                  actionLabel: store.tr('تحميل بيانات تجريبية', 'Load Sample Data'),
                  onAction: store.loadSampleData,
                ),
                const SizedBox(height: 16),
              ],

              // Connected Apps Hub (Golden Hybrid v1 read-only cached summaries)
              ConnectedAppsSection(
                store: store,
                onOpenSettings: () => onNavigateIndex(8),
              ),
              const SizedBox(height: 18),

              // Quick Metrics 2x2
              Row(
                children: [
                  Expanded(
                    child: MetricTile(
                      label: store.tr('صافي الشهر', 'Monthly Net'),
                      value: Money.formatMinor(
                        finance.netBalanceMinor,
                        currency: store.currency,
                        privacyHidden: store.privacyMode,
                      ),
                      icon: Icons.account_balance_wallet_rounded,
                      accent: finance.netBalanceMinor >= 0 ? p.tealAccent : p.danger,
                      onTap: () => onNavigateIndex(3),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: MetricTile(
                      label: store.tr('مهام اليوم', 'Today Tasks'),
                      value: '${todayTasks.length}',
                      icon: Icons.check_circle_outline_rounded,
                      accent: p.primaryAccent,
                      onTap: () => onNavigateIndex(1),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: MetricTile(
                      label: store.tr('بطاقات المراجعة', 'Due Flashcards'),
                      value: '$dueCards',
                      icon: Icons.school_rounded,
                      accent: p.warning,
                      onTap: () => onNavigateIndex(4),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: MetricTile(
                      label: store.tr('العادات النشطة', 'Active Habits'),
                      value: '${store.habits.length}',
                      icon: Icons.track_changes_rounded,
                      accent: p.tealAccent,
                      onTap: () => onNavigateIndex(2),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 18),
              SectionHeader(title: store.tr('نشاط آخر 7 أيام', 'Last 7 Days Activity')),
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 16, 14, 12),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: stats.weeklySeries.map((day) {
                      final ratio = day.score / maxScore;
                      return Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '${day.score}',
                              style: TextStyle(fontSize: 10, color: p.textMuted, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 4),
                            Container(
                              height: 54,
                              alignment: Alignment.bottomCenter,
                              child: Container(
                                width: 16,
                                height: (ratio * 50).clamp(6, 50),
                                decoration: BoxDecoration(
                                  color: day.score > 0
                                      ? p.tealAccent.withValues(alpha: day.date == today ? 1.0 : 0.65)
                                      : p.divider,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              day.label,
                              style: TextStyle(
                                fontSize: 11,
                                color: day.date == today ? p.tealAccent : p.textSecondary,
                                fontWeight: day.date == today ? FontWeight.w700 : FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),

              if (todayTasks.isNotEmpty) ...[
                const SizedBox(height: 18),
                SectionHeader(
                  title: store.tr('مهام اليوم', 'Today\'s Tasks'),
                  trailing: TextButton(
                    onPressed: () => onNavigateIndex(1),
                    child: Text(store.tr('الكل', 'See all')),
                  ),
                ),
                Card(
                  child: Column(
                    children: todayTasks.take(4).map((t) {
                      return CheckboxListTile(
                        value: t.completed,
                        onChanged: (_) => store.toggleTask(t.id),
                        title: Text(
                          t.title,
                          style: TextStyle(
                            color: p.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 14,
                          ),
                        ),
                        subtitle: Text(
                          '${t.category} • ${t.priority.toUpperCase()}',
                          style: TextStyle(color: p.textMuted, fontSize: 11),
                        ),
                        activeColor: p.tealAccent,
                        checkboxShape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                      );
                    }).toList(),
                  ),
                ),
              ],

              if (store.habits.isNotEmpty) ...[
                const SizedBox(height: 18),
                SectionHeader(
                  title: store.tr('عادات اليوم', 'Today\'s Habits'),
                  trailing: TextButton(
                    onPressed: () => onNavigateIndex(2),
                    child: Text(store.tr('عرض', 'View')),
                  ),
                ),
                ...store.habits.take(3).map((h) {
                  final log = store.habitLogFor(h.id, today);
                  final isDone = log?.status == 'done';
                  final isSkip = log?.status == 'skip';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        title: Text(h.title, style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w600)),
                        subtitle: Text(
                          '🔥 ${store.habitStreak(h.id)} ${store.tr('يوم', 'days')}',
                          style: TextStyle(color: p.textSecondary, fontSize: 12),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              onPressed: () => store.setHabitStatus(h.id, today, 'skip'),
                              icon: Icon(
                                Icons.ac_unit_rounded,
                                size: 20,
                                color: isSkip ? p.warning : p.textMuted,
                              ),
                              tooltip: store.tr('تجميد/تخطي', 'Freeze/Skip'),
                            ),
                            IconButton.filled(
                              onPressed: () => store.setHabitStatus(h.id, today, 'done'),
                              style: IconButton.styleFrom(
                                backgroundColor: isDone ? p.tealAccent : p.cardElevated,
                                foregroundColor: isDone ? const Color(0xFF04261F) : p.textSecondary,
                              ),
                              icon: const Icon(Icons.check_rounded, size: 20),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }),
              ],

              if (pinnedNotes.isNotEmpty) ...[
                const SizedBox(height: 18),
                SectionHeader(title: store.tr('ملاحظات مثبتة', 'Pinned Notes')),
                ...pinnedNotes.map((n) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Card(
                        child: ListTile(
                          leading: Icon(Icons.push_pin_rounded, color: p.primaryAccent, size: 20),
                          title: Text(n.title, style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w700)),
                          subtitle: Text(
                            n.content,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(color: p.textSecondary, fontSize: 12),
                          ),
                          onTap: () => onNavigateIndex(5),
                        ),
                      ),
                    )),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
