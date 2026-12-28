import 'package:material_ui/material_ui.dart';
import '../core/data/hub_store.dart';
import '../core/models/goals_models.dart';
import '../core/models/models.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/goals_progress_engine.dart';
import '../widgets/common.dart';
import '../widgets/confetti_overlay.dart';
import '../widgets/curved_tab_header.dart';
import 'goals/goals_dialogs.dart';
import 'goals/goals_hub_screen.dart';
import 'habits_screen.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({
    super.key,
    required this.store,
    required this.onOpenMenu,
    required this.onOpenSettings,
    this.onOpenTimer,
  });

  final HubStore store;
  final VoidCallback onOpenMenu;
  final VoidCallback onOpenSettings;
  final VoidCallback? onOpenTimer;

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);
  String _filter = 'all'; // all | pending | done

  @override
  void initState() {
    super.initState();
    _tabs.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  Color _priorityColor(AppPalette p, String pr) => switch (pr) {
        'urgent' => p.danger,
        'high' => p.warning,
        'medium' => p.primaryAccent,
        _ => p.textMuted,
      };

  Future<void> _showAddTask() async {
    final titleCtrl = TextEditingController();
    final notesCtrl = TextEditingController();
    String priority = 'medium';
    String category = 'Personal';
    String recurrence = 'none';

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.cardBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => Padding(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                widget.store.tr('مهمة جديدة', 'New Task'),
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: context.palette.textPrimary),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: titleCtrl,
                autofocus: true,
                decoration: InputDecoration(labelText: widget.store.tr('العنوان', 'Title')),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: notesCtrl,
                decoration: InputDecoration(labelText: widget.store.tr('ملاحظات (اختياري)', 'Notes (optional)')),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: priority,
                      decoration: InputDecoration(labelText: widget.store.tr('الأولوية', 'Priority')),
                      items: ['low', 'medium', 'high', 'urgent']
                          .map((v) => DropdownMenuItem(value: v, child: Text(v.toUpperCase(), style: const TextStyle(fontSize: 13))))
                          .toList(),
                      onChanged: (v) => setModal(() => priority = v ?? 'medium'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: category,
                      decoration: InputDecoration(labelText: widget.store.tr('التصنيف', 'Category')),
                      items: ['Personal', 'Work', 'Learning', 'Finance', 'Household']
                          .map((v) => DropdownMenuItem(value: v, child: Text(v, style: const TextStyle(fontSize: 13))))
                          .toList(),
                      onChanged: (v) => setModal(() => category = v ?? 'Personal'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: recurrence,
                decoration: InputDecoration(labelText: widget.store.tr('التكرار', 'Repeat')),
                items: [
                  DropdownMenuItem(value: 'none', child: Text(widget.store.tr('بدون تكرار', 'No repeat'))),
                  DropdownMenuItem(value: 'daily', child: Text(widget.store.tr('يومياً', 'Daily'))),
                  DropdownMenuItem(value: 'weekly', child: Text(widget.store.tr('أسبوعياً', 'Weekly'))),
                  DropdownMenuItem(value: 'monthly', child: Text(widget.store.tr('شهرياً', 'Monthly'))),
                ],
                onChanged: (v) => setModal(() => recurrence = v ?? 'none'),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  if (titleCtrl.text.trim().isEmpty) return;
                  widget.store.addTask(
                    title: titleCtrl.text,
                    notes: notesCtrl.text,
                    priority: priority,
                    category: category,
                    recurrence: recurrence,
                  );
                  Navigator.pop(ctx);
                },
                child: Text(widget.store.tr('حفظ المهمة', 'Save Task')),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showEditGoal(GoalRecord g) async {
    final titleCtrl = TextEditingController(text: g.title);
    final dateCtrl = TextEditingController(text: g.targetDate);
    String category = ['Career', 'Learning', 'Health', 'Finance', 'Personal'].contains(g.category) ? g.category : 'Career';
    int progress = g.progress;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModal) => AlertDialog(
          title: Text(widget.store.tr('تعديل الهدف', 'Edit Goal')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleCtrl,
                  autofocus: true,
                  decoration: InputDecoration(labelText: widget.store.tr('عنوان الهدف', 'Title')),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  decoration: InputDecoration(labelText: widget.store.tr('التصنيف', 'Category')),
                  items: ['Career', 'Learning', 'Health', 'Finance', 'Personal']
                      .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                      .toList(),
                  onChanged: (v) => setModal(() => category = v ?? g.category),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: dateCtrl,
                  decoration: InputDecoration(
                    labelText: widget.store.tr('تاريخ الاستهداف (YYYY-MM-DD)', 'Target Date (YYYY-MM-DD)'),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Text(widget.store.tr('التقدم:', 'Progress:'), style: const TextStyle(fontSize: 12.5)),
                    Expanded(
                      child: Slider(
                        value: progress.toDouble(),
                        min: 0,
                        max: 100,
                        divisions: 20,
                        onChanged: (v) => setModal(() => progress = v.round()),
                      ),
                    ),
                    Text('$progress%', style: const TextStyle(fontWeight: FontWeight.w800)),
                  ],
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(ctx);
                _confirmDeleteGoal(g);
              },
              style: TextButton.styleFrom(foregroundColor: context.palette.danger),
              child: Text(widget.store.tr('حذف', 'Delete')),
            ),
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(widget.store.tr('إلغاء', 'Cancel'))),
            FilledButton(
              onPressed: () {
                final wasDone = g.progress >= 100;
                widget.store.updateGoal(
                  id: g.id,
                  title: titleCtrl.text,
                  category: category,
                  targetDate: dateCtrl.text.trim(),
                  progress: progress,
                );
                Navigator.pop(ctx);
                if (!wasDone && progress >= 100) {
                  _celebrateGoal(titleCtrl.text.trim().isEmpty ? g.title : titleCtrl.text.trim());
                }
              },
              child: Text(widget.store.tr('حفظ', 'Save')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDeleteGoal(GoalRecord g) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(widget.store.tr('حذف الهدف؟', 'Delete Goal?')),
        content: Text(
          widget.store.tr(
            'هل تريد حذف الهدف "${g.title}" نهائياً؟',
            'Delete "${g.title}" permanently?',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(widget.store.tr('إلغاء', 'Cancel'))),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: context.palette.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(widget.store.tr('حذف', 'Delete')),
          ),
        ],
      ),
    );
    if (ok == true) {
      await widget.store.deleteGoal(g.id);
    }
  }

  Future<void> _showAddMilestoneDialog(GoalRecord g) async {
    final ctrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(widget.store.tr('معلم / خطوة جديدة', 'New Milestone')),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: InputDecoration(hintText: widget.store.tr('مثال: إنهاء القسم الأول', 'e.g. Finish module 1')),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(widget.store.tr('إلغاء', 'Cancel'))),
          FilledButton(
            onPressed: () {
              if (ctrl.text.trim().isNotEmpty) {
                widget.store.addGoalMilestone(g.id, ctrl.text.trim());
              }
              Navigator.pop(ctx);
            },
            child: Text(widget.store.tr('إضافة', 'Add')),
          ),
        ],
      ),
    );
  }

  void _celebrateGoal(String title) {
    if (!mounted) return;
    showConfettiOverlay(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: context.palette.tealAccent,
        content: Text(
          widget.store.tr(
            '🎉 مبروك! حققت الهدف "$title" بنسبة 100%',
            '🎉 Awesome! You completed "$title"!',
          ),
          style: const TextStyle(color: Color(0xFF04261F), fontWeight: FontWeight.w800),
        ),
      ),
    );
  }

  void _updateGoalWithCelebration(HubStore store, GoalRecord g, int newProgress) {
    final wasDone = g.progress >= 100;
    store.updateGoalProgress(g.id, newProgress);
    if (!wasDone && newProgress >= 100) {
      _celebrateGoal(g.title);
    }
  }

  Widget _buildTaskCard(BuildContext context, AppPalette p, HubStore store, TaskRecord t) {
    final prColor = _priorityColor(p, t.priority);
    final isDone = t.completed;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Dismissible(
        key: ValueKey('task_${t.id}'),
        background: Container(
          alignment: AlignmentDirectional.centerStart,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: p.tealAccent.withValues(alpha: 0.22),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Icon(Icons.check_circle_rounded, color: p.tealAccent),
        ),
        secondaryBackground: Container(
          alignment: AlignmentDirectional.centerEnd,
          padding: const EdgeInsets.symmetric(horizontal: 20),
          decoration: BoxDecoration(
            color: p.danger.withValues(alpha: 0.22),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Icon(Icons.delete_outline_rounded, color: p.danger),
        ),
        confirmDismiss: (direction) async {
          if (direction == DismissDirection.startToEnd) {
            await store.toggleTask(t.id);
            return false;
          } else {
            await store.deleteTask(t.id);
            return true;
          }
        },
        child: Card(
          color: isDone ? p.cardBg.withValues(alpha: 0.65) : null,
          child: ListTile(
            leading: Checkbox(
              value: isDone,
              onChanged: (_) => store.toggleTask(t.id),
              activeColor: p.tealAccent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
            ),
            title: Text(
              t.title,
              style: TextStyle(
                color: isDone ? p.textMuted : p.textPrimary,
                decoration: isDone ? TextDecoration.lineThrough : null,
                fontWeight: FontWeight.w600,
              ),
            ),
            subtitle: Wrap(
              spacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    color: isDone ? p.tealAccent.withValues(alpha: 0.6) : prColor,
                    shape: BoxShape.circle,
                  ),
                ),
                Text(
                  '${t.category}${t.dueDate.isNotEmpty ? ' • ${t.dueDate}' : ''}',
                  style: TextStyle(fontSize: 11, color: p.textSecondary),
                ),
                if (t.recurrence != 'none')
                  Icon(Icons.repeat_rounded, size: 12, color: p.primaryAccent),
              ],
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (!isDone && widget.onOpenTimer != null)
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: store.tr('مؤقت تركيز', 'Focus Timer'),
                    icon: Icon(Icons.timer_outlined, size: 19, color: p.primaryAccent),
                    onPressed: widget.onOpenTimer,
                  ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  icon: Icon(Icons.delete_outline_rounded, size: 19, color: p.textMuted),
                  onPressed: () => store.deleteTask(t.id),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActiveGoalCard(AppPalette p, HubStore store, GoalRecord g) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      g.title,
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: p.textPrimary),
                    ),
                  ),
                  Text(
                    '${g.progress}%',
                    style: TextStyle(fontWeight: FontWeight.w800, color: p.tealAccent, fontSize: 13),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: store.tr('إنجاز 100%', 'Mark 100% done'),
                    icon: Icon(Icons.check_circle_outline_rounded, color: p.tealAccent, size: 20),
                    onPressed: () => _updateGoalWithCelebration(store, g, 100),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: store.tr('تعديل', 'Edit'),
                    icon: Icon(Icons.edit_outlined, color: p.textSecondary, size: 18),
                    onPressed: () => _showEditGoal(g),
                  ),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: store.tr('حذف', 'Delete'),
                    icon: Icon(Icons.delete_outline_rounded, color: p.textMuted, size: 18),
                    onPressed: () => _confirmDeleteGoal(g),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Slider(
                value: g.progress.toDouble(),
                min: 0,
                max: 100,
                divisions: 20,
                activeColor: p.tealAccent,
                onChanged: (v) => _updateGoalWithCelebration(store, g, v.round()),
              ),
              if (g.milestones.isNotEmpty) ...[
                ...g.milestones.map((m) => InkWell(
                      borderRadius: BorderRadius.circular(8),
                      onTap: () async {
                        final wasDone = g.progress >= 100;
                        await store.toggleGoalMilestone(g.id, m.id);
                        final updated = store.goals.where((x) => x.id == g.id).firstOrNull;
                        if (!wasDone && updated != null && updated.progress >= 100) {
                          _celebrateGoal(updated.title);
                        }
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 3),
                        child: Row(
                          children: [
                            Icon(
                              m.done ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                              size: 17,
                              color: m.done ? p.tealAccent : p.textMuted,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                m.title,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: m.done ? p.textMuted : p.textPrimary,
                                  decoration: m.done ? TextDecoration.lineThrough : null,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )),
                const SizedBox(height: 4),
              ],
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${g.category}${g.targetDate.isNotEmpty ? ' • ${g.targetDate}' : ''}',
                      style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _showAddMilestoneDialog(g),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.add_rounded, size: 15),
                    label: Text(store.tr('خطوة', 'Step'), style: const TextStyle(fontSize: 11.5)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompletedGoalCard(AppPalette p, HubStore store, GoalRecord g) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            p.tealAccent.withValues(alpha: 0.16),
            p.cardBg,
            p.warning.withValues(alpha: 0.10),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.tealAccent.withValues(alpha: 0.55), width: 1.3),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: p.tealAccent.withValues(alpha: 0.20),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.verified_rounded, color: p.tealAccent, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  g.title,
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5, color: p.textPrimary),
                ),
                const SizedBox(height: 2),
                Text(
                  '🎉 ${store.tr('مكتمل 100%', 'Achieved 100%')} • ${g.category}',
                  style: TextStyle(fontSize: 11.5, color: p.tealAccent, fontWeight: FontWeight.w600),
                ),
              ],
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: store.tr('تعديل', 'Edit'),
            icon: Icon(Icons.edit_outlined, size: 18, color: p.textSecondary),
            onPressed: () => _showEditGoal(g),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: store.tr('حذف', 'Delete'),
            icon: Icon(Icons.delete_outline_rounded, size: 18, color: p.textMuted),
            onPressed: () => _confirmDeleteGoal(g),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final store = widget.store;

    final allTasks = store.tasks;
    final pendingTasks = allTasks.where((t) => !t.completed).toList();
    final completedTasks = allTasks.where((t) => t.completed).toList();

    final visibleGoals = store.goals.where((g) => g.status != GoalStatus.archived).toList();
    final activeGoals = visibleGoals.where((g) => g.progress < 100 && g.status != GoalStatus.completed).toList();
    final completedGoals = visibleGoals.where((g) => g.progress >= 100 || g.status == GoalStatus.completed).toList();
    final overallLifePct = GoalsProgressEngine.computeOverallLifeProgress(store.goals, store.tasks);

    return Scaffold(
      floatingActionButton: _tabs.index == 2
          ? null
          : Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).size.width >= 900 ? 0 : 84),
              child: FloatingActionButton.extended(
                onPressed: () => _tabs.index == 0 ? _showAddTask() : showCreateOrEditGoalSheet(context, store),
                icon: const Icon(Icons.add_rounded),
                label: Text(store.tr('إضافة', 'Add')),
              ),
            ),
      body: Column(
        children: [
          CurvedTabHeader(
            title: store.tr('المهام والأهداف', 'Tasks & Habits'),
            subtitle: store.tr('مهامك، أهدافك وعاداتك اليومية', 'Tasks, goals & daily habits'),
            onOpenMenu: widget.onOpenMenu,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Container(
              height: 48,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: p.cardBg,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: p.divider),
              ),
              child: TabBar(
                controller: _tabs,
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                indicator: BoxDecoration(
                  color: p.tealAccent,
                  borderRadius: BorderRadius.circular(20),
                ),
                labelColor: const Color(0xFF04261F),
                unselectedLabelColor: p.textSecondary,
                labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13),
                unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                tabs: [
                  Tab(text: store.tr('المهام', 'Tasks')),
                  Tab(text: store.tr('الأهداف', 'Goals')),
                  Tab(text: store.tr('العادات', 'Habits')),
                ],
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                // Tab 0: Tasks
                ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 172),
                  children: [
                    Wrap(
                      spacing: 8,
                      children: [
                        ChoiceChip(
                          label: Text('${store.tr('الكل', 'All')} (${allTasks.length})'),
                          selected: _filter == 'all',
                          onSelected: (_) => setState(() => _filter = 'all'),
                        ),
                        ChoiceChip(
                          label: Text('${store.tr('المتبقية', 'Pending')} (${pendingTasks.length})'),
                          selected: _filter == 'pending',
                          onSelected: (_) => setState(() => _filter = 'pending'),
                        ),
                        ChoiceChip(
                          label: Text('${store.tr('المكتملة', 'Done')} (${completedTasks.length})'),
                          selected: _filter == 'done',
                          onSelected: (_) => setState(() => _filter = 'done'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    if (_filter == 'all') ...[
                      if (allTasks.isEmpty)
                        EmptyStateCard(
                          icon: Icons.check_box_outlined,
                          title: store.tr('لا توجد مهام هنا', 'No tasks here'),
                          subtitle: store.tr('أضف مهمة جديدة باستخدام زر الإضافة بالأسفل.', 'Tap Add below to create your first task.'),
                        )
                      else ...[
                        ...pendingTasks.map((t) => _buildTaskCard(context, p, store, t)),
                        if (completedTasks.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                            child: Row(
                              children: [
                                Icon(Icons.task_alt_rounded, size: 17, color: p.tealAccent),
                                const SizedBox(width: 6),
                                Text(
                                  store.tr('المكتملة (${completedTasks.length})', 'Completed (${completedTasks.length})'),
                                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: p.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 4),
                          ...completedTasks.map((t) => _buildTaskCard(context, p, store, t)),
                        ],
                      ],
                    ] else if (_filter == 'pending') ...[
                      if (pendingTasks.isEmpty)
                        EmptyStateCard(
                          icon: Icons.celebration_rounded,
                          title: store.tr('أنجزت كل مهامك!', 'All tasks completed!'),
                          subtitle: store.tr('لا توجد مهام متبقية حالياً.', 'Nothing pending right now.'),
                        )
                      else
                        ...pendingTasks.map((t) => _buildTaskCard(context, p, store, t)),
                    ] else ...[
                      if (completedTasks.isEmpty)
                        EmptyStateCard(
                          icon: Icons.check_circle_outline_rounded,
                          title: store.tr('لا توجد مهام مكتملة بعد', 'No completed tasks yet'),
                          subtitle: store.tr('علّم على أي مهمة لتظهر هنا.', 'Check off a task to see it here.'),
                        )
                      else
                        ...completedTasks.map((t) => _buildTaskCard(context, p, store, t)),
                    ],
                  ],
                ),

                // Tab 1: Goals (Embedded Goals Hub entry + quick active/achieved cards)
                ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 172),
                  children: [
                    Container(
                      margin: const EdgeInsets.only(bottom: 14),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            p.tealAccent.withValues(alpha: 0.18),
                            p.cardBg,
                            p.primaryAccent.withValues(alpha: 0.14),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: p.tealAccent.withValues(alpha: 0.35)),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              ProgressRing(
                                progress: overallLifePct / 100.0,
                                size: 54,
                                strokeWidth: 6,
                                color: p.tealAccent,
                                child: Text(
                                  '$overallLifePct%',
                                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w900, color: p.textPrimary),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      store.tr('نظام الأهداف الكامل', 'Goals Hub'),
                                      style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: p.textPrimary),
                                    ),
                                    Text(
                                      store.tr(
                                        '${store.activeLifeAreas.length} مجالات • ${activeGoals.length} نشط • ${completedGoals.length} مكتمل',
                                        '${store.activeLifeAreas.length} areas • ${activeGoals.length} active • ${completedGoals.length} done',
                                      ),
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
                              Expanded(
                                child: FilledButton.icon(
                                  icon: const Icon(Icons.dashboard_customize_rounded, size: 16),
                                  label: Text(store.tr('فتح اللوحة الكاملة', 'Open Full Hub'), style: const TextStyle(fontSize: 12.5)),
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(builder: (_) => GoalsHubScreen(store: store)),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              FilledButton.tonalIcon(
                                icon: const Icon(Icons.auto_awesome_rounded, size: 16),
                                label: Text(store.tr('قوالب', 'Templates'), style: const TextStyle(fontSize: 12)),
                                onPressed: () => showGoalTemplatesSheet(context, store),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (visibleGoals.isEmpty)
                      EmptyStateCard(
                        icon: Icons.flag_outlined,
                        title: store.tr('لا توجد أهداف بعد', 'No goals yet'),
                        subtitle: store.tr('حدد أهدافك الكبرى وتابع تقدمك خطوة بخطوة.', 'Define your big goals and track progress step by step.'),
                      )
                    else ...[
                      if (activeGoals.isNotEmpty)
                        ...activeGoals.map((g) => InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () => showGoalDetailSheet(context, store, g.id),
                              child: _buildActiveGoalCard(p, store, g),
                            ))
                      else if (completedGoals.isNotEmpty)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Row(
                              children: [
                                Icon(Icons.emoji_events_rounded, color: p.warning, size: 22),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    store.tr('رائع! أنجزت جميع أهدافك الحالية 🎉', 'Amazing! All current goals achieved 🎉'),
                                    style: TextStyle(fontWeight: FontWeight.w700, color: p.textPrimary),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (completedGoals.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                          child: Row(
                            children: [
                              Icon(Icons.emoji_events_rounded, size: 18, color: p.warning),
                              const SizedBox(width: 6),
                              Text(
                                store.tr(
                                  'الأهداف المحققة (${completedGoals.length}) 🎉',
                                  'Achieved Goals (${completedGoals.length}) 🎉',
                                ),
                                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: p.tealAccent),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 6),
                        ...completedGoals.map((g) => InkWell(
                              borderRadius: BorderRadius.circular(18),
                              onTap: () => showGoalDetailSheet(context, store, g.id),
                              child: _buildCompletedGoalCard(p, store, g),
                            )),
                      ],
                    ],
                  ],
                ),

                // Tab 2: Habits (merged from HabitsScreen)
                HabitsTabBody(
                  store: store,
                  onOpenSettings: widget.onOpenSettings,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
