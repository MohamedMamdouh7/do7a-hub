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

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final store = widget.store;

    final tasks = store.tasks.where((t) {
      if (_filter == 'pending') return !t.completed;
      if (_filter == 'done') return t.completed;
      return true;
    }).toList();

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
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
            children: [
              Wrap(
                spacing: 8,
                children: [
                  ChoiceChip(
                    label: Text(store.tr('الكل', 'All')),
                    selected: _filter == 'all',
                    onSelected: (_) => setState(() => _filter = 'all'),
                  ),
                  ChoiceChip(
                    label: Text(store.tr('المتبقية', 'Pending')),
                    selected: _filter == 'pending',
                    onSelected: (_) => setState(() => _filter = 'pending'),
                  ),
                  ChoiceChip(
                    label: Text(store.tr('المكتملة', 'Done')),
                    selected: _filter == 'done',
                    onSelected: (_) => setState(() => _filter = 'done'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (tasks.isEmpty)
                EmptyStateCard(
                  icon: Icons.check_box_outlined,
                  title: store.tr('لا توجد مهام هنا', 'No tasks here'),
                  subtitle: store.tr('أضف مهمة جديدة باستخدام زر الإضافة بالأسفل.', 'Tap Add below to create your first task.'),
                )
              else
                ...tasks.map((t) {
                  final prColor = _priorityColor(p, t.priority);
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      child: ListTile(
                        leading: Checkbox(
                          value: t.completed,
                          onChanged: (_) => store.toggleTask(t.id),
                          activeColor: p.tealAccent,
                        ),
                        title: Text(
                          t.title,
                          style: TextStyle(
                            color: t.completed ? p.textMuted : p.textPrimary,
                            decoration: t.completed ? TextDecoration.lineThrough : null,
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
                              decoration: BoxDecoration(color: prColor, shape: BoxShape.circle),
                            ),
                            Text(
                              '${t.category} • ${t.dueDate}',
                              style: TextStyle(fontSize: 11, color: p.textSecondary),
                            ),
                          ],
                        ),
                        trailing: IconButton(
                          icon: Icon(Icons.delete_outline_rounded, size: 20, color: p.textMuted),
                          onPressed: () => store.deleteTask(t.id),
                        ),
                      ),
                    ),
                  );
                }),
            ],
          ),
          ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
            children: [
              if (store.goals.isEmpty)
                EmptyStateCard(
                  icon: Icons.flag_outlined,
                  title: store.tr('لا توجد أهداف بعد', 'No goals yet'),
                  subtitle: store.tr('حدد أهدافك الكبرى وتابع تقدمك خطوة بخطوة.', 'Define your big goals and track progress step by step.'),
                )
              else
                ...store.goals.map((g) => Padding(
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
                                    style: TextStyle(fontWeight: FontWeight.w800, color: p.tealAccent),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Slider(
                                value: g.progress.toDouble(),
                                min: 0,
                                max: 100,
                                divisions: 20,
                                activeColor: p.tealAccent,
                                onChanged: (v) => store.updateGoalProgress(g.id, v.round()),
                              ),
                              Text(
                                '${g.category}${g.targetDate.isNotEmpty ? ' • ${g.targetDate}' : ''}',
                                style: TextStyle(fontSize: 12, color: p.textSecondary),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )),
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
