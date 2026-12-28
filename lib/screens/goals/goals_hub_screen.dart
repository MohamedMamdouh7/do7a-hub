import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../../core/data/hub_store.dart';
import '../../core/models/goals_models.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/goals_progress_engine.dart';
import '../../core/utils/money.dart';
import '../../widgets/common.dart';
import '../../widgets/curved_tab_header.dart';
import 'goals_dialogs.dart';
import 'goals_views_tab.dart';

/// Full embedded 5-tab Goals Hub opened from Tasks → Goals.
/// Tabs: Overview | Goals | Plan | Insights | Reviews
class GoalsHubScreen extends StatefulWidget {
  const GoalsHubScreen({super.key, required this.store});
  final HubStore store;

  @override
  State<GoalsHubScreen> createState() => _GoalsHubScreenState();
}

class _GoalsHubScreenState extends State<GoalsHubScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 5, vsync: this);
  String _planWindow = 'today'; // today | week | month | overdue
  String _reviewPeriod = 'weekly'; // daily | weekly | monthly | yearly

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Future<void> _openQuickAddMenu() async {
    final store = widget.store;
    final p = context.palette;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.cardBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: Icon(Icons.flag_rounded, color: p.tealAccent),
              title: Text(store.tr('هدف جديد', 'New Goal')),
              onTap: () {
                Navigator.pop(ctx);
                showCreateOrEditGoalSheet(context, store);
              },
            ),
            ListTile(
              leading: Icon(Icons.folder_special_outlined, color: p.primaryAccent),
              title: Text(store.tr('مشروع جديد', 'New Project')),
              onTap: () {
                Navigator.pop(ctx);
                showCreateProjectSheet(context, store);
              },
            ),
            ListTile(
              leading: Icon(Icons.auto_awesome_rounded, color: p.warning),
              title: Text(store.tr('استخدام قالب جاهز', 'Use Goal Template')),
              onTap: () {
                Navigator.pop(ctx);
                showGoalTemplatesSheet(context, store);
              },
            ),
            ListTile(
              leading: Icon(Icons.category_outlined, color: p.tealAccent),
              title: Text(store.tr('إدارة مجالات الحياة', 'Manage Life Areas')),
              onTap: () {
                Navigator.pop(ctx);
                showLifeAreasManagerSheet(context, store);
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    final p = context.palette;

    return ListenableBuilder(
      listenable: store,
      builder: (context, _) => Scaffold(
        floatingActionButton: FloatingActionButton.extended(
          onPressed: _openQuickAddMenu,
          icon: const Icon(Icons.add_rounded),
          label: Text(store.tr('إضافة', 'Add')),
        ),
        body: Column(
          children: [
            CurvedTabHeader(
              title: store.tr('نظام الأهداف', 'Goals Hub'),
              subtitle: store.tr('حياتك • أهدافك • تقدمك', 'Your Life. Your Goals. Your Progress.'),
              onOpenMenu: () => Navigator.pop(context),
              actions: [
                IconButton(
                  tooltip: store.tr('مجالات الحياة', 'Life Areas'),
                  style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.12)),
                  icon: const Icon(Icons.category_outlined),
                  onPressed: () => showLifeAreasManagerSheet(context, store),
                ),
                IconButton(
                  tooltip: store.tr('رجوع', 'Back'),
                  style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.12)),
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 4),
              child: Container(
                height: 44,
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: p.cardBg,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: p.divider),
                ),
                child: TabBar(
                  controller: _tabs,
                  isScrollable: false,
                  indicatorSize: TabBarIndicatorSize.tab,
                  dividerColor: Colors.transparent,
                  indicator: BoxDecoration(
                    color: p.tealAccent,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  labelColor: const Color(0xFF04261F),
                  unselectedLabelColor: p.textSecondary,
                  labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 11.2),
                  unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 11.2),
                  labelPadding: EdgeInsets.zero,
                  tabs: [
                    Tab(text: store.tr('عام', 'Overview')),
                    Tab(text: store.tr('الأهداف', 'Goals')),
                    Tab(text: store.tr('الخطة', 'Plan')),
                    Tab(text: store.tr('تحليل', 'Insights')),
                    Tab(text: store.tr('مراجعة', 'Reviews')),
                  ],
                ),
              ),
            ),
            Expanded(
              child: TabBarView(
                controller: _tabs,
                children: [
                  _buildOverviewTab(context, p, store),
                  GoalsViewsTab(store: store),
                  _buildPlanTab(context, p, store),
                  _buildInsightsTab(context, p, store),
                  _buildReviewsTab(context, p, store),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---- Tab 0: Dashboard Overview ----
  Widget _buildOverviewTab(BuildContext context, AppPalette p, HubStore store) {
    final today = DateUtil.todayISO();
    final overall = GoalsProgressEngine.computeOverallLifeProgress(store.goals, store.tasks);
    final activeCount = store.goals.where((g) => g.status == GoalStatus.active).length;
    final doneCount = store.goals.where((g) => g.status == GoalStatus.completed || g.progress >= 100).length;
    final plannedCount = store.goals.where((g) => g.status == GoalStatus.planned).length;
    final onHoldCount = store.goals.where((g) => g.status == GoalStatus.onHold).length;
    final overdueGoals = store.goals.where((g) => GoalsProgressEngine.isOverdue(g, today)).toList();

    final todayTasks = store.tasks.where((t) => !t.completed && (t.dueDate.isEmpty || t.dueDate == today)).take(4).toList();
    final upcoming = store.goals
        .where((g) => g.targetDate.isNotEmpty && g.status != GoalStatus.completed && g.status != GoalStatus.archived)
        .toList()
      ..sort((a, b) => a.targetDate.compareTo(b.targetDate));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      children: [
        // Overall Life Progress Hero
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [p.tealAccent.withValues(alpha: 0.22), p.cardBg, p.primaryAccent.withValues(alpha: 0.14)],
            ),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(color: p.tealAccent.withValues(alpha: 0.35)),
          ),
          child: Row(
            children: [
              ProgressRing(
                progress: overall / 100.0,
                size: 74,
                strokeWidth: 8,
                color: p.tealAccent,
                child: Text('$overall%', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: p.textPrimary)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(store.tr('التقدم العام للحياة', 'Overall Life Progress'), style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: p.textPrimary)),
                    const SizedBox(height: 4),
                    Text(
                      store.tr('$activeCount نشط • $doneCount مكتمل • ${overdueGoals.length} متأخر',
                          '$activeCount active • $doneCount completed • ${overdueGoals.length} overdue'),
                      style: TextStyle(fontSize: 12, color: p.textSecondary),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        // Summary Status Strip
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _StatPill(label: store.tr('نشط', 'Active'), value: '$activeCount', color: p.tealAccent),
              _StatPill(label: store.tr('مكتمل', 'Done'), value: '$doneCount', color: p.primaryAccent),
              _StatPill(label: store.tr('مخطط', 'Planned'), value: '$plannedCount', color: p.textSecondary),
              _StatPill(label: store.tr('معلّق', 'On Hold'), value: '$onHoldCount', color: p.warning),
              _StatPill(label: store.tr('متأخر', 'Overdue'), value: '${overdueGoals.length}', color: p.danger),
            ],
          ),
        ),
        const SizedBox(height: 14),
        // Smart 48h Deadline & Weekly Review Alert Banner
        () {
          final soonLimit = DateUtil.addDaysISO(today, 2);
          final dueSoon = store.goals
              .where((g) =>
                  g.status == GoalStatus.active &&
                  g.targetDate.isNotEmpty &&
                  g.targetDate.compareTo(soonLimit) <= 0)
              .toList();
          final isFriday = DateTime.now().weekday == DateTime.friday;
          if (dueSoon.isEmpty && !isFriday) return const SizedBox.shrink();
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: p.warning.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: p.warning.withValues(alpha: 0.40)),
            ),
            child: Row(
              children: [
                Icon(Icons.notifications_active_outlined, size: 18, color: p.warning),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    dueSoon.isNotEmpty
                        ? store.tr(
                            'تنبيه: ${dueSoon.length} أهداف قريبة الموعد أو متأخرة',
                            'Heads up: ${dueSoon.length} goal(s) due within 48h or overdue',
                          )
                        : store.tr('اليوم الجمعة — وقت المراجعة الأسبوعية!', 'Friday — time for your Weekly Review!'),
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.textPrimary),
                  ),
                ),
                TextButton(
                  onPressed: () => _tabs.animateTo(dueSoon.isNotEmpty ? 2 : 4),
                  child: Text(store.tr('عرض', 'View'), style: const TextStyle(fontSize: 11.5)),
                ),
              ],
            ),
          );
        }(),
        // Quick Actions
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            FilledButton.tonalIcon(
              icon: const Icon(Icons.flag_rounded, size: 16),
              label: Text(store.tr('هدف', 'Goal')),
              onPressed: () => showCreateOrEditGoalSheet(context, store),
            ),
            FilledButton.tonalIcon(
              icon: const Icon(Icons.folder_special_outlined, size: 16),
              label: Text(store.tr('مشروع', 'Project')),
              onPressed: () => showCreateProjectSheet(context, store),
            ),
            FilledButton.tonalIcon(
              icon: const Icon(Icons.auto_awesome_rounded, size: 16),
              label: Text(store.tr('قوالب', 'Templates')),
              onPressed: () => showGoalTemplatesSheet(context, store),
            ),
            FilledButton.tonalIcon(
              icon: const Icon(Icons.sync_rounded, size: 16),
              label: Text(store.tr('مزامنة الروابط', 'Sync Linked')),
              onPressed: () async {
                final count = await store.autoSyncLinkedGoals();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(store.tr('تم تحديث $count أهداف مرتبطة', 'Updated $count linked goal(s)'))),
                  );
                }
              },
            ),
            FilledButton.tonalIcon(
              icon: const Icon(Icons.rate_review_outlined, size: 16),
              label: Text(store.tr('مراجعة', 'Review')),
              onPressed: () => _tabs.animateTo(4),
            ),
          ],
        ),
        // Life Balance Insight Card (strongest vs needs focus)
        () {
          final areasWithGoals = store.activeLifeAreas
              .map((a) => (
                    area: a,
                    pct: GoalsProgressEngine.computeAreaProgress(a.id, store.goals, store.tasks),
                    count: store.goals.where((g) => g.lifeAreaId == a.id && g.status != GoalStatus.archived).length,
                  ))
              .where((e) => e.count > 0)
              .toList()
            ..sort((a, b) => b.pct.compareTo(a.pct));
          if (areasWithGoals.length < 2) return const SizedBox.shrink();
          final best = areasWithGoals.first;
          final low = areasWithGoals.last;
          return Container(
            margin: const EdgeInsets.only(top: 14),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: p.cardBg,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: p.divider),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(store.tr('توازن الحياة', 'Life Balance'), style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: p.textPrimary)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(store.tr('الأقوى', 'Strongest'), style: TextStyle(fontSize: 10.5, color: p.textMuted)),
                          Text('${best.area.displayName(store.isAr)} (${best.pct}%)',
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: p.tealAccent)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(store.tr('يحتاج تركيز', 'Needs Focus'), style: TextStyle(fontSize: 10.5, color: p.textMuted)),
                          Text('${low.area.displayName(store.isAr)} (${low.pct}%)',
                              maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: p.warning)),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        }(),
        const SizedBox(height: 16),
        SectionHeader(title: store.tr('مجالات الحياة', 'Life Areas')),
        ...store.activeLifeAreas.map((a) {
          final pct = GoalsProgressEngine.computeAreaProgress(a.id, store.goals, store.tasks);
          final cnt = store.goals.where((g) => g.lifeAreaId == a.id && g.status != GoalStatus.archived).length;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Icon(a.icon, size: 18, color: a.color),
                        const SizedBox(width: 8),
                        Expanded(child: Text(a.displayName(store.isAr), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5))),
                        Text('$cnt • $pct%', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: a.color)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(5),
                      child: LinearProgressIndicator(
                        value: (pct / 100.0).clamp(0.0, 1.0),
                        minHeight: 5,
                        backgroundColor: p.divider,
                        valueColor: AlwaysStoppedAnimation(a.color),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
        if (todayTasks.isNotEmpty) ...[
          const SizedBox(height: 12),
          SectionHeader(title: store.tr('تركيز اليوم', "Today's Focus")),
          Card(
            child: Column(
              children: todayTasks.map((t) => CheckboxListTile(
                    dense: true,
                    value: t.completed,
                    activeColor: p.tealAccent,
                    onChanged: (_) => store.toggleTask(t.id),
                    title: Text(t.title),
                  )).toList(),
            ),
          ),
        ],
        if (upcoming.isNotEmpty) ...[
          const SizedBox(height: 12),
          SectionHeader(title: store.tr('المواعيد القادمة', 'Upcoming Deadlines')),
          ...upcoming.take(4).map((g) => Card(
                child: ListTile(
                  dense: true,
                  leading: Icon(
                    GoalsProgressEngine.isOverdue(g, today) ? Icons.warning_amber_rounded : Icons.event_outlined,
                    color: GoalsProgressEngine.isOverdue(g, today) ? p.danger : p.warning,
                  ),
                  title: Text(g.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${g.targetDate} • ${GoalsProgressEngine.remainingLabel(g.targetDate, today, store.isAr)}', style: const TextStyle(fontSize: 11)),
                  onTap: () => showGoalDetailSheet(context, store, g.id),
                ),
              )),
        ],
      ],
    );
  }

  // ---- Tab 2: Planning (Today / Week / Month / Overdue) ----
  Widget _buildPlanTab(BuildContext context, AppPalette p, HubStore store) {
    final today = DateUtil.todayISO();
    final weekEnd = DateUtil.addDaysISO(today, 7);
    final monthEnd = DateUtil.addDaysISO(today, 30);

    bool matches(String date) {
      if (date.isEmpty) return _planWindow == 'today';
      return switch (_planWindow) {
        'today' => date == today,
        'week' => date.compareTo(today) >= 0 && date.compareTo(weekEnd) <= 0,
        'month' => date.compareTo(today) >= 0 && date.compareTo(monthEnd) <= 0,
        _ => date.compareTo(today) < 0,
      };
    }

    final goalsFiltered = store.goals
        .where((g) => g.status != GoalStatus.archived && g.status != GoalStatus.completed && matches(g.targetDate))
        .toList();
    final tasksFiltered = store.tasks.where((t) => !t.completed && matches(t.dueDate)).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (final e in [
              ('today', store.tr('اليوم', 'Today')),
              ('week', store.tr('الأسبوع', 'This Week')),
              ('month', store.tr('الشهر', 'This Month')),
              ('overdue', store.tr('متأخر', 'Overdue')),
            ])
              ChoiceChip(
                selected: _planWindow == e.$1,
                label: Text(e.$2, style: const TextStyle(fontSize: 12)),
                onSelected: (_) => setState(() => _planWindow = e.$1),
              ),
          ],
        ),
        const SizedBox(height: 12),
        SectionHeader(title: '${store.tr('الأهداف', 'Goals')} (${goalsFiltered.length})'),
        if (goalsFiltered.isEmpty)
          Card(child: Padding(padding: const EdgeInsets.all(14), child: Text(store.tr('لا توجد أهداف في هذه الفترة.', 'No goals in this window.'), style: TextStyle(color: p.textSecondary))))
        else
          ...goalsFiltered.map((g) => Card(
                child: ListTile(
                  title: Text(g.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${g.targetDate} • ${GoalsProgressEngine.remainingLabel(g.targetDate, today, store.isAr)}'),
                  trailing: Text('${g.progress}%', style: TextStyle(fontWeight: FontWeight.w900, color: p.tealAccent)),
                  onTap: () => showGoalDetailSheet(context, store, g.id),
                ),
              )),
        const SizedBox(height: 14),
        SectionHeader(title: '${store.tr('المهام', 'Tasks')} (${tasksFiltered.length})'),
        if (tasksFiltered.isEmpty)
          Card(child: Padding(padding: const EdgeInsets.all(14), child: Text(store.tr('لا توجد مهام في هذه الفترة.', 'No tasks in this window.'), style: TextStyle(color: p.textSecondary))))
        else
          ...tasksFiltered.map((t) => Card(
                child: CheckboxListTile(
                  value: t.completed,
                  activeColor: p.tealAccent,
                  onChanged: (_) => store.toggleTask(t.id),
                  title: Text(t.title),
                  subtitle: Text(t.dueDate, style: const TextStyle(fontSize: 11)),
                ),
              )),
      ],
    );
  }

  // ---- Tab 3: Insights, Timeline, Vision Board & Export ----
  Widget _buildInsightsTab(BuildContext context, AppPalette p, HubStore store) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      children: [
        // Vision Board
        SectionHeader(
          title: store.tr('لوحة الرؤية (Vision Board)', 'Vision Board'),
          trailing: TextButton.icon(
            icon: const Icon(Icons.add_rounded, size: 16),
            label: Text(store.tr('بطاقة', 'Card')),
            onPressed: () async {
              final tCtrl = TextEditingController();
              final cCtrl = TextEditingController();
              await showDialog<void>(
                context: context,
                builder: (dctx) => AlertDialog(
                  title: Text(store.tr('إضافة للوحة الرؤية', 'Add Vision Card')),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextField(controller: tCtrl, autofocus: true, decoration: InputDecoration(labelText: store.tr('العنوان', 'Title'))),
                      const SizedBox(height: 8),
                      TextField(controller: cCtrl, decoration: InputDecoration(labelText: store.tr('رسالة / إلهام', 'Caption'))),
                    ],
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(dctx), child: Text(store.tr('إلغاء', 'Cancel'))),
                    FilledButton(
                      onPressed: () {
                        if (tCtrl.text.trim().isNotEmpty) {
                          store.addVisionItem(title: tCtrl.text, caption: cCtrl.text);
                        }
                        Navigator.pop(dctx);
                      },
                      child: Text(store.tr('حفظ', 'Save')),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
        if (store.visionItems.isEmpty)
          Card(child: Padding(padding: const EdgeInsets.all(14), child: Text(store.tr('أضف رؤيتك وأهدافك الملهمة هنا.', 'Add inspiring vision cards here.'), style: TextStyle(color: p.textSecondary))))
        else
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: store.visionItems.map((v) => Container(
                  width: (MediaQuery.of(context).size.width - 42) / 2,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: v.color.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: v.color.withValues(alpha: 0.4)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(v.title, style: TextStyle(fontWeight: FontWeight.w800, color: p.textPrimary))),
                          InkWell(
                            onTap: () => store.deleteVisionItem(v.id),
                            child: Icon(Icons.close_rounded, size: 15, color: p.textMuted),
                          ),
                        ],
                      ),
                      if (v.caption.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(v.caption, style: TextStyle(fontSize: 11.5, color: p.textSecondary)),
                      ],
                    ],
                  ),
                )).toList(),
          ),
        const SizedBox(height: 16),
        // Progress Timeline
        SectionHeader(title: store.tr('الخط الزمني للتقدم', 'Progress Timeline')),
        if (store.progressLogs.isEmpty)
          Card(child: Padding(padding: const EdgeInsets.all(14), child: Text(store.tr('تُسجل تحديثات تقدم أهدافك هنا تلقائياً.', 'Goal progress updates are logged automatically here.'), style: TextStyle(color: p.textSecondary))))
        else
          ...store.progressLogs.take(12).map((log) {
            final goal = store.goals.where((g) => g.id == log.entityId).firstOrNull;
            return Card(
              child: ListTile(
                dense: true,
                leading: Icon(Icons.trending_up_rounded, color: p.tealAccent, size: 18),
                title: Text(goal?.title ?? log.note, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(
                  '${log.previousProgress}% → ${log.newProgress}% • ${log.createdAt.length >= 10 ? log.createdAt.substring(0, 10) : log.createdAt}',
                  style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                ),
              ),
            );
          }),
        const SizedBox(height: 14),
        // Portable Goals JSON Export & Import
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.upload_rounded, size: 17),
                label: Text(store.tr('تصدير JSON', 'Export JSON'), style: const TextStyle(fontSize: 12)),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: store.exportGoalsJson()));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(store.tr('تم نسخ بيانات الأهداف إلى الحافظة', 'Goals JSON copied'))),
                    );
                  }
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: FilledButton.tonalIcon(
                icon: const Icon(Icons.download_rounded, size: 17),
                label: Text(store.tr('استيراد JSON', 'Import JSON'), style: const TextStyle(fontSize: 12)),
                onPressed: () async {
                  final clip = await Clipboard.getData(Clipboard.kTextPlain);
                  final ok = clip?.text != null && await store.importGoalsJson(clip!.text!);
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(ok
                            ? store.tr('تم استيراد ودمج بيانات الأهداف بنجاح', 'Goals data imported & merged')
                            : store.tr('انسخ ملف JSON صالح للأهداف أولاً', 'Copy valid Goals JSON to clipboard first')),
                      ),
                    );
                  }
                },
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ---- Tab 4: Structured Reviews + Personal Journal ----
  Widget _buildReviewsTab(BuildContext context, AppPalette p, HubStore store) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 120),
      children: [
        Wrap(
          spacing: 6,
          children: [
            for (final e in [
              ('daily', store.tr('يومي', 'Daily')),
              ('weekly', store.tr('أسبوعي', 'Weekly')),
              ('monthly', store.tr('شهري', 'Monthly')),
              ('yearly', store.tr('سنوي', 'Yearly')),
            ])
              ChoiceChip(
                selected: _reviewPeriod == e.$1,
                label: Text(e.$2, style: const TextStyle(fontSize: 12)),
                onSelected: (_) => setState(() => _reviewPeriod = e.$1),
              ),
          ],
        ),
        const SizedBox(height: 10),
        FilledButton.icon(
          icon: const Icon(Icons.rate_review_rounded, size: 18),
          label: Text(store.tr('تسجيل مراجعة $_reviewPeriod جديدة', 'Start New $_reviewPeriod Review')),
          onPressed: () => _showNewReviewDialog(context, store, _reviewPeriod),
        ),
        const SizedBox(height: 14),
        SectionHeader(title: '${store.tr('المراجعات المحفوظة', 'Saved Reviews')} (${store.reviews.length})'),
        if (store.reviews.isEmpty)
          Card(child: Padding(padding: const EdgeInsets.all(14), child: Text(store.tr('احفظ مراجعاتك اليومية والأسبوعية والشهرية والسنوية هنا.', 'Save daily, weekly, monthly, and yearly reviews permanently.'), style: TextStyle(color: p.textSecondary))))
        else
          ...store.reviews.take(10).map((r) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${r.periodType.toUpperCase()} • ${r.periodKey}', style: TextStyle(fontWeight: FontWeight.w800, color: p.tealAccent, fontSize: 12)),
                      if (r.wins.isNotEmpty) Text('🏆 ${r.wins}', style: const TextStyle(fontSize: 12.5)),
                      if (r.lessons.isNotEmpty) Text('💡 ${r.lessons}', style: TextStyle(fontSize: 12, color: p.textSecondary)),
                      if (r.nextPriorities.isNotEmpty) Text('🎯 ${r.nextPriorities}', style: TextStyle(fontSize: 12, color: p.textSecondary)),
                    ],
                  ),
                ),
              )),
        const SizedBox(height: 16),
        SectionHeader(
          title: '${store.tr('اليوميات المرتبطة بالأهداف', 'Personal Journal')} (${store.journalEntries.length})',
          trailing: TextButton.icon(
            icon: const Icon(Icons.add_rounded, size: 16),
            label: Text(store.tr('تدوينة', 'Entry')),
            onPressed: () => _showNewJournalDialog(context, store),
          ),
        ),
        if (store.journalEntries.isEmpty)
          Card(child: Padding(padding: const EdgeInsets.all(14), child: Text(store.tr('اكتب تدوينة واربطها بهدف أو مجال حياة.', 'Write entries linked to goals or life areas.'), style: TextStyle(color: p.textSecondary))))
        else
          ...store.journalEntries.take(10).map((j) => Card(
                child: ListTile(
                  title: Text(j.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text('${j.date}\n${j.body}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 11.5)),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, size: 18),
                    onPressed: () => store.deleteJournalEntry(j.id),
                  ),
                ),
              )),
      ],
    );
  }

  Future<void> _showNewReviewDialog(BuildContext context, HubStore store, String periodType) async {
    final winsCtrl = TextEditingController();
    final challengesCtrl = TextEditingController();
    final lessonsCtrl = TextEditingController();
    final nextCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (dctx) => AlertDialog(
        title: Text('${store.tr('مراجعة', 'Review')} ($periodType)'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: winsCtrl, maxLines: 2, decoration: InputDecoration(labelText: store.tr('الإنجازات', 'Wins'))),
              const SizedBox(height: 8),
              TextField(controller: challengesCtrl, maxLines: 2, decoration: InputDecoration(labelText: store.tr('التحديات', 'Challenges'))),
              const SizedBox(height: 8),
              TextField(controller: lessonsCtrl, maxLines: 2, decoration: InputDecoration(labelText: store.tr('الدروس المستفادة', 'Lessons Learned'))),
              const SizedBox(height: 8),
              TextField(controller: nextCtrl, maxLines: 2, decoration: InputDecoration(labelText: store.tr('أولويات الفترة القادمة', 'Next Priorities'))),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dctx), child: Text(store.tr('إلغاء', 'Cancel'))),
          FilledButton(
            onPressed: () {
              store.saveReview(
                periodType: periodType,
                periodKey: DateUtil.todayISO(),
                wins: winsCtrl.text,
                challenges: challengesCtrl.text,
                lessons: lessonsCtrl.text,
                nextPriorities: nextCtrl.text,
              );
              Navigator.pop(dctx);
            },
            child: Text(store.tr('حفظ', 'Save')),
          ),
        ],
      ),
    );
  }

  Future<void> _showNewJournalDialog(BuildContext context, HubStore store) async {
    final titleCtrl = TextEditingController();
    final bodyCtrl = TextEditingController();
    String? goalId;
    await showDialog<void>(
      context: context,
      builder: (dctx) => AlertDialog(
        title: Text(store.tr('تدوينة جديدة', 'New Journal Entry')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: titleCtrl, autofocus: true, decoration: InputDecoration(labelText: store.tr('العنوان', 'Title'))),
              const SizedBox(height: 8),
              TextField(controller: bodyCtrl, maxLines: 3, decoration: InputDecoration(labelText: store.tr('المحتوى', 'Body'))),
              if (store.goals.isNotEmpty) ...[
                const SizedBox(height: 8),
                DropdownButtonFormField<String?>(
                  initialValue: goalId,
                  decoration: InputDecoration(labelText: store.tr('ربط بهدف (اختياري)', 'Link Goal')),
                  items: [
                    DropdownMenuItem<String?>(value: null, child: Text(store.tr('بدون', 'None'))),
                    ...store.goals.map((g) => DropdownMenuItem<String?>(value: g.id, child: Text(g.title, overflow: TextOverflow.ellipsis))),
                  ],
                  onChanged: (v) => goalId = v,
                ),
              ],
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dctx), child: Text(store.tr('إلغاء', 'Cancel'))),
          FilledButton(
            onPressed: () {
              if (titleCtrl.text.trim().isNotEmpty) {
                store.addJournalEntry(title: titleCtrl.text, body: bodyCtrl.text, goalId: goalId);
              }
              Navigator.pop(dctx);
            },
            child: Text(store.tr('حفظ', 'Save')),
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Container(
      margin: const EdgeInsetsDirectional.only(end: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: p.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: p.divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(value, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w900, color: color)),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontSize: 11.5, color: p.textSecondary)),
        ],
      ),
    );
  }
}
