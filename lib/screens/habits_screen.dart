import 'package:material_ui/material_ui.dart';
import '../core/data/hub_store.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/money.dart';
import '../widgets/common.dart';

class HabitsScreen extends StatelessWidget {
  const HabitsScreen({super.key, required this.store, required this.onOpenMenu});
  final HubStore store;
  final VoidCallback onOpenMenu;

  Future<void> _showAddHabit(BuildContext context) async {
    final ctrl = TextEditingController();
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
              store.tr('عادة جديدة', 'New Habit'),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: context.palette.textPrimary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              autofocus: true,
              decoration: InputDecoration(labelText: store.tr('اسم العادة', 'Habit name')),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                if (ctrl.text.trim().isEmpty) return;
                store.addHabit(title: ctrl.text);
                Navigator.pop(ctx);
              },
              child: Text(store.tr('إضافة العادة', 'Add Habit')),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddWorkout(BuildContext context) async {
    final titleCtrl = TextEditingController();
    final minsCtrl = TextEditingController(text: '40');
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
              store.tr('تسجيل تمرين', 'Log Workout'),
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: context.palette.textPrimary),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: titleCtrl,
              autofocus: true,
              decoration: InputDecoration(labelText: store.tr('نوع التمرين', 'Workout title')),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: minsCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: store.tr('المدة (دقيقة)', 'Duration (min)')),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () {
                if (titleCtrl.text.trim().isEmpty) return;
                store.addWorkout(
                  title: titleCtrl.text,
                  durationMinutes: int.tryParse(minsCtrl.text) ?? 30,
                );
                Navigator.pop(ctx);
              },
              child: Text(store.tr('حفظ التمرين', 'Save Workout')),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final today = DateUtil.todayISO();
    final last7 = List.generate(7, (i) => DateUtil.addDaysISO(today, -(6 - i)));

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(onPressed: onOpenMenu, icon: const Icon(Icons.menu_rounded)),
        title: Text(store.tr('العادات والصحة', 'Habits & Health')),
        actions: [
          IconButton(
            onPressed: () => _showAddWorkout(context),
            tooltip: store.tr('تسجيل تمرين', 'Log Workout'),
            icon: const Icon(Icons.fitness_center_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddHabit(context),
        icon: const Icon(Icons.add_rounded),
        label: Text(store.tr('عادة', 'Habit')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        children: [
          SectionHeader(title: store.tr('متابعة العادات (آخر 7 أيام)', 'Habits Tracker (Last 7 Days)')),
          if (store.habits.isEmpty)
            EmptyStateCard(
              icon: Icons.track_changes_rounded,
              title: store.tr('لا توجد عادات بعد', 'No habits yet'),
              subtitle: store.tr('أضف عاداتك اليومية وتابع الاستمرارية مع خيار التجميد (Skip/Freeze).',
                  'Add daily habits and track streaks with Skip/Freeze support.'),
            )
          else
            ...store.habits.map((h) {
              final todayLog = store.habitLogFor(h.id, today);
              final isDone = todayLog?.status == 'done';
              final isSkip = todayLog?.status == 'skip';
              final streak = store.habitStreak(h.id);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Dismissible(
                  key: ValueKey('habit_${h.id}'),
                  background: Container(
                    alignment: AlignmentDirectional.centerStart,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: BoxDecoration(
                      color: p.tealAccent.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(Icons.check_circle_rounded, color: p.tealAccent, size: 28),
                  ),
                  secondaryBackground: Container(
                    alignment: AlignmentDirectional.centerEnd,
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: BoxDecoration(
                      color: p.warning.withValues(alpha: 0.25),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Icon(Icons.ac_unit_rounded, color: p.warning, size: 28),
                  ),
                  confirmDismiss: (direction) async {
                    if (direction == DismissDirection.startToEnd) {
                      await store.setHabitStatus(h.id, today, 'done');
                    } else {
                      await store.setHabitStatus(h.id, today, 'skip');
                    }
                    return false;
                  },
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(h.title, style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: p.textPrimary)),
                                  const SizedBox(height: 2),
                                  Text(
                                    '🔥 $streak ${store.tr('يوم متتالي', 'day streak')} • ${h.category}',
                                    style: TextStyle(fontSize: 12, color: p.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            IconButton(
                              onPressed: () => store.setHabitStatus(h.id, today, 'skip'),
                              icon: Icon(Icons.ac_unit_rounded, color: isSkip ? p.warning : p.textMuted),
                              tooltip: store.tr('تجميد اليوم', 'Freeze/Skip'),
                            ),
                            const SizedBox(width: 4),
                            IconButton.filled(
                              onPressed: () => store.setHabitStatus(h.id, today, 'done'),
                              style: IconButton.styleFrom(
                                backgroundColor: isDone ? p.tealAccent : p.cardElevated,
                                foregroundColor: isDone ? const Color(0xFF04261F) : p.textSecondary,
                              ),
                              icon: const Icon(Icons.check_rounded),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: last7.map((d) {
                            final log = store.habitLogFor(h.id, d);
                            final bg = log?.status == 'done'
                                ? p.tealAccent
                                : log?.status == 'skip'
                                    ? p.warning
                                    : p.cardElevated;
                            return Expanded(
                              child: GestureDetector(
                                onTap: () => store.setHabitStatus(h.id, d, 'done'),
                                child: Column(
                                  children: [
                                    Container(
                                      width: 24,
                                      height: 24,
                                      decoration: BoxDecoration(
                                        color: bg,
                                        borderRadius: BorderRadius.circular(7),
                                        border: d == today ? Border.all(color: Colors.white.withValues(alpha: 0.7), width: 1.5) : null,
                                      ),
                                      child: log?.status == 'done'
                                          ? const Icon(Icons.check_rounded, size: 14, color: Color(0xFF04261F))
                                          : log?.status == 'skip'
                                              ? const Icon(Icons.ac_unit_rounded, size: 12, color: Colors.black87)
                                              : null,
                                    ),
                                    const SizedBox(height: 3),
                                    Text(
                                      DateUtil.shortWeekday(d, store.isAr),
                                      style: TextStyle(fontSize: 9, color: p.textMuted),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                      ),
                    ),
                  ),
                ),
              );
            }),

          const SizedBox(height: 18),
          SectionHeader(title: store.tr('سجل التمارين', 'Workout Log')),
          if (store.workouts.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  store.tr('لم تسجل تمارين بعد.', 'No workouts logged yet.'),
                  style: TextStyle(color: p.textSecondary),
                ),
              ),
            )
          else
            ...store.workouts.map((w) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: p.primaryAccent.withValues(alpha: 0.16),
                        child: Icon(Icons.fitness_center_rounded, color: p.primaryAccent, size: 20),
                      ),
                      title: Text(w.title, style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w600)),
                      subtitle: Text('${w.date} • ${w.durationMinutes} min', style: TextStyle(color: p.textSecondary, fontSize: 12)),
                    ),
                  ),
                )),
        ],
      ),
    );
  }
}
