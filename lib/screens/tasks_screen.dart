import 'package:material_ui/material_ui.dart';
import '../core/data/hub_store.dart';
import '../core/theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/curved_tab_header.dart';

class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key, required this.store, required this.onOpenMenu});
  final HubStore store;
  final VoidCallback onOpenMenu;

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  String _filter = 'all'; // all | pending | done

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
                          .map((v) => DropdownMenuItem(value: v, child: Text(v.toUpperCase())))
                          .toList(),
                      onChanged: (v) => setModal(() => priority = v ?? 'medium'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: category,
                      decoration: InputDecoration(labelText: widget.store.tr('التصنيف', 'Category')),
                      items: ['Personal', 'Work', 'Learning', 'Finance', 'Home']
                          .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                          .toList(),
                      onChanged: (v) => setModal(() => category = v ?? 'Personal'),
                    ),
                  ),
                ],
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

  Future<void> _showAddGoal() async {
    final titleCtrl = TextEditingController();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.cardBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.store.tr('هدف جديد', 'New Goal'),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: context.palette.textPrimary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: titleCtrl,
              autofocus: true,
              decoration: InputDecoration(labelText: widget.store.tr('عنوان الهدف', 'Goal title')),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                if (titleCtrl.text.trim().isEmpty) return;
                widget.store.addGoal(title: titleCtrl.text);
                Navigator.pop(ctx);
              },
              child: Text(widget.store.tr('إضافة الهدف', 'Add Goal')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTaskCard(BuildContext context, AppPalette p, HubStore store, dynamic t) {
    final prColor = _priorityColor(p, t.priority as String);
    final isDone = t.completed as bool;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Card(
        color: isDone ? p.cardBg.withValues(alpha: 0.65) : null,
        child: ListTile(
          leading: Checkbox(
            value: isDone,
            onChanged: (_) => store.toggleTask(t.id as String),
            activeColor: p.tealAccent,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
          ),
          title: Text(
            t.title as String,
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
                decoration: BoxDecoration(color: isDone ? p.tealAccent.withValues(alpha: 0.6) : prColor, shape: BoxShape.circle),
              ),
              Text(
                '${t.category}${((t.dueDate as String).isNotEmpty) ? ' • ${t.dueDate}' : ''}',
                style: TextStyle(fontSize: 11, color: p.textSecondary),
              ),
            ],
          ),
          trailing: IconButton(
            icon: Icon(Icons.delete_outline_rounded, size: 20, color: p.textMuted),
            onPressed: () => store.deleteTask(t.id as String),
          ),
        ),
      ),
    );
  }

  void _updateGoalWithCelebration(HubStore store, dynamic g, int newProgress) {
    final wasDone = (g.progress as int) >= 100;
    store.updateGoalProgress(g.id as String, newProgress);
    if (!wasDone && newProgress >= 100 && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: context.palette.tealAccent,
          content: Text(
            store.tr(
              '🎉 مبروك! حققت الهدف "${g.title}" بنسبة 100%',
              '🎉 Awesome! You completed "${g.title}"!',
            ),
            style: const TextStyle(color: Color(0xFF04261F), fontWeight: FontWeight.w800),
          ),
        ),
      );
    }
  }

  Widget _buildActiveGoalCard(AppPalette p, HubStore store, dynamic g) {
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
                      g.title as String,
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: p.textPrimary),
                    ),
                  ),
                  Text(
                    '${g.progress}%',
                    style: TextStyle(fontWeight: FontWeight.w800, color: p.tealAccent),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    visualDensity: VisualDensity.compact,
                    tooltip: store.tr('إنجاز 100%', 'Mark 100% done'),
                    icon: Icon(Icons.check_circle_outline_rounded, color: p.tealAccent, size: 22),
                    onPressed: () => _updateGoalWithCelebration(store, g, 100),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Slider(
                value: (g.progress as int).toDouble(),
                min: 0,
                max: 100,
                divisions: 20,
                activeColor: p.tealAccent,
                onChanged: (v) => _updateGoalWithCelebration(store, g, v.round()),
              ),
              Text(
                '${g.category}${(g.targetDate as String).isNotEmpty ? ' • ${g.targetDate}' : ''}',
                style: TextStyle(fontSize: 12, color: p.textSecondary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCompletedGoalCard(AppPalette p, HubStore store, dynamic g) {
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
                  g.title as String,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                    color: p.textPrimary,
                  ),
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
            tooltip: store.tr('إعادة فتح الهدف', 'Reopen goal'),
            icon: Icon(Icons.replay_rounded, size: 19, color: p.textSecondary),
            onPressed: () => store.updateGoalProgress(g.id as String, 80),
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

    final activeGoals = store.goals.where((g) => g.progress < 100).toList();
    final completedGoals = store.goals.where((g) => g.progress >= 100).toList();

    return Scaffold(
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).size.width >= 900 ? 0 : 84),
        child: FloatingActionButton.extended(
          onPressed: () => _tabs.index == 0 ? _showAddTask() : _showAddGoal(),
          icon: const Icon(Icons.add_rounded),
          label: Text(store.tr('إضافة', 'Add')),
        ),
      ),
      body: Column(
        children: [
          CurvedTabHeader(
            title: store.tr('المهام والأهداف', 'Tasks & Goals'),
            subtitle: store.tr('تنظيم يومك ومتابعة أهدافك', 'Organize your day & track goals'),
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
                labelStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
                unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                tabs: [
                  Tab(text: store.tr('المهام', 'Tasks')),
                  Tab(text: store.tr('الأهداف', 'Goals')),
                ],
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                // Tasks Tab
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

                // Goals Tab
                ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 172),
                  children: [
                    if (store.goals.isEmpty)
                      EmptyStateCard(
                        icon: Icons.flag_outlined,
                        title: store.tr('لا توجد أهداف بعد', 'No goals yet'),
                        subtitle: store.tr('حدد أهدافك الكبرى وتابع تقدمك خطوة بخطوة.', 'Define your big goals and track progress step by step.'),
                      )
                    else ...[
                      if (activeGoals.isNotEmpty) ...[
                        ...activeGoals.map((g) => _buildActiveGoalCard(p, store, g)),
                      ] else if (completedGoals.isNotEmpty)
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
                        ...completedGoals.map((g) => _buildCompletedGoalCard(p, store, g)),
                      ],
                    ],
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
