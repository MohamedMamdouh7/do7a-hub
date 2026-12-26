import 'package:material_ui/material_ui.dart';
import '../core/data/hub_store.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/money.dart';

/// Global Quick Add bottom sheet accessible from the main app shell.
Future<void> showGlobalQuickAdd(BuildContext context, HubStore store) async {
  String mode = 'task'; // task | expense | income | habit | note | event
  final titleCtrl = TextEditingController();
  final extraCtrl = TextEditingController();

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.palette.cardBg,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setModal) {
        final p = ctx.palette;
        final isAmount = mode == 'expense' || mode == 'income';
        final isNote = mode == 'note';
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 18, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                store.tr('إضافة سريعة', 'Quick Add'),
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.textPrimary),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  ('task', store.tr('مهمة', 'Task'), Icons.check_circle_outline),
                  ('expense', store.tr('مصروف', 'Expense'), Icons.arrow_upward),
                  ('income', store.tr('دخل', 'Income'), Icons.arrow_downward),
                  ('habit', store.tr('عادة', 'Habit'), Icons.track_changes),
                  ('note', store.tr('ملاحظة', 'Note'), Icons.note_add_outlined),
                  ('event', store.tr('موعد', 'Event'), Icons.event_outlined),
                ].map((it) {
                  return ChoiceChip(
                    avatar: Icon(it.$3, size: 15),
                    label: Text(it.$2, style: const TextStyle(fontSize: 12)),
                    selected: mode == it.$1,
                    onSelected: (_) => setModal(() => mode = it.$1),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: titleCtrl,
                autofocus: true,
                decoration: InputDecoration(labelText: store.tr('العنوان / الوصف', 'Title / Description')),
              ),
              if (isAmount || isNote) ...[
                const SizedBox(height: 10),
                TextField(
                  controller: extraCtrl,
                  keyboardType: isAmount
                      ? const TextInputType.numberWithOptions(decimal: true)
                      : TextInputType.multiline,
                  maxLines: isNote ? 3 : 1,
                  decoration: InputDecoration(
                    labelText: isAmount
                        ? '${store.tr('المبلغ', 'Amount')} (${store.currency})'
                        : store.tr('المحتوى', 'Content'),
                  ),
                ),
              ],
              const SizedBox(height: 14),
              FilledButton.icon(
                icon: const Icon(Icons.check_rounded),
                label: Text(store.tr('حفظ', 'Save')),
                onPressed: () {
                  final title = titleCtrl.text.trim();
                  if (title.isEmpty) return;
                  if (mode == 'task') {
                    store.addTask(title: title);
                  } else if (mode == 'habit') {
                    store.addHabit(title: title);
                  } else if (mode == 'note') {
                    store.addNote(title: title, content: extraCtrl.text);
                  } else if (mode == 'event') {
                    store.addEvent(title: title, date: DateUtil.todayISO());
                  } else {
                    try {
                      final minor = Money.parseMajorToMinor(extraCtrl.text);
                      if (minor <= 0) return;
                      store.addTransaction(
                        type: mode,
                        amountMinor: minor,
                        title: title,
                        category: mode == 'income' ? 'Income' : 'General',
                      );
                    } catch (_) {
                      return;
                    }
                  }
                  Navigator.pop(ctx);
                },
              ),
            ],
          ),
        );
      },
    ),
  );
}
