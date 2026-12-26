import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../core/data/hub_store.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/money.dart';
import '../widgets/common.dart';

// ---------------------------------------------------------------------------
// 5. Learning Hub (Subjects, Study Sessions, SM-2 Flashcards)
// ---------------------------------------------------------------------------
class LearningScreen extends StatefulWidget {
  const LearningScreen({super.key, required this.store, required this.onOpenMenu});
  final HubStore store;
  final VoidCallback onOpenMenu;

  @override
  State<LearningScreen> createState() => _LearningScreenState();
}

class _LearningScreenState extends State<LearningScreen> {
  String? _revealedCardId;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final store = widget.store;
    final today = DateUtil.todayISO();
    final dueCards = store.flashcards.where((c) => c.nextReviewDate.compareTo(today) <= 0).toList();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(onPressed: widget.onOpenMenu, icon: const Icon(Icons.menu_rounded)),
        title: Text(store.tr('التعلم والبطاقات', 'Learning Hub')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        children: [
          SectionHeader(title: '${store.tr('مراجعة البطاقات (SM-2)', 'Flashcards Review (SM-2)')} (${dueCards.length})'),
          if (dueCards.isEmpty)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(store.tr('أحسنت! لا توجد بطاقات مستحقة اليوم.', 'All caught up! No cards due today.'),
                    style: TextStyle(color: p.textSecondary)),
              ),
            )
          else ...[
            () {
              final card = dueCards.first;
              final revealed = _revealedCardId == card.id;
              return Card(
                child: Padding(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(card.front, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: p.textPrimary)),
                      const SizedBox(height: 12),
                      if (revealed) ...[
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: p.cardElevated,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(card.back, style: TextStyle(color: p.tealAccent, fontSize: 14)),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton(
                                onPressed: () {
                                  store.reviewFlashcard(card.id, 1);
                                  setState(() => _revealedCardId = null);
                                },
                                child: Text(store.tr('أعد', 'Again')),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton(
                                onPressed: () {
                                  store.reviewFlashcard(card.id, 4);
                                  setState(() => _revealedCardId = null);
                                },
                                child: Text(store.tr('جيد', 'Good')),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: FilledButton.tonal(
                                onPressed: () {
                                  store.reviewFlashcard(card.id, 5);
                                  setState(() => _revealedCardId = null);
                                },
                                child: Text(store.tr('سهل', 'Easy')),
                              ),
                            ),
                          ],
                        ),
                      ] else
                        FilledButton.tonal(
                          onPressed: () => setState(() => _revealedCardId = card.id),
                          child: Text(store.tr('إظهار الإجابة', 'Show Answer')),
                        ),
                    ],
                  ),
                ),
              );
            }(),
          ],
          const SizedBox(height: 18),
          SectionHeader(title: store.tr('المسارات والمواد', 'Subjects')),
          if (store.subjects.isEmpty)
            EmptyStateCard(
              icon: Icons.menu_book_rounded,
              title: store.tr('لا توجد مواد بعد', 'No subjects yet'),
              subtitle: store.tr('حمّل البيانات التجريبية من الرئيسية أو الإعدادات لاستعراض المسارات.',
                  'Load sample data from Home or Settings to preview study tracks.'),
            )
          else
            ...store.subjects.map((sub) {
              final ratio = sub.targetHours > 0 ? (sub.completedHours / sub.targetHours).clamp(0.0, 1.0) : 0.0;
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
                                store.isAr ? sub.nameAr : sub.name,
                                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: p.textPrimary),
                              ),
                            ),
                            Text(
                              '${sub.completedHours.toStringAsFixed(1)} / ${sub.targetHours.toStringAsFixed(0)}h',
                              style: TextStyle(fontWeight: FontWeight.w700, color: p.tealAccent, fontSize: 12),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(sub.courseName, style: TextStyle(fontSize: 12, color: p.textSecondary)),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: ratio,
                            minHeight: 6,
                            backgroundColor: p.divider,
                            valueColor: AlwaysStoppedAnimation(p.primaryAccent),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Align(
                          alignment: AlignmentDirectional.centerEnd,
                          child: TextButton.icon(
                            onPressed: () => store.addStudySession(
                              subjectId: sub.id,
                              topic: store.tr('جلسة دراسة سريعة', 'Quick study session'),
                              minutes: 30,
                            ),
                            icon: const Icon(Icons.add_rounded, size: 16),
                            label: Text(store.tr('+30 دقيقة', '+30 min')),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 6. Knowledge Vault (Notes)
// ---------------------------------------------------------------------------
class KnowledgeScreen extends StatefulWidget {
  const KnowledgeScreen({super.key, required this.store, required this.onOpenMenu});
  final HubStore store;
  final VoidCallback onOpenMenu;

  @override
  State<KnowledgeScreen> createState() => _KnowledgeScreenState();
}

class _KnowledgeScreenState extends State<KnowledgeScreen> {
  String _query = '';

  Future<void> _showAddNote() async {
    final titleCtrl = TextEditingController();
    final contentCtrl = TextEditingController();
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
            Text(widget.store.tr('ملاحظة جديدة', 'New Note'),
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: context.palette.textPrimary)),
            const SizedBox(height: 12),
            TextField(controller: titleCtrl, decoration: InputDecoration(labelText: widget.store.tr('العنوان', 'Title'))),
            const SizedBox(height: 10),
            TextField(
              controller: contentCtrl,
              maxLines: 4,
              decoration: InputDecoration(labelText: widget.store.tr('المحتوى', 'Content')),
            ),
            const SizedBox(height: 14),
            FilledButton(
              onPressed: () {
                if (titleCtrl.text.trim().isEmpty) return;
                widget.store.addNote(title: titleCtrl.text, content: contentCtrl.text);
                Navigator.pop(ctx);
              },
              child: Text(widget.store.tr('حفظ الملاحظة', 'Save Note')),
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
    final q = _query.trim().toLowerCase();
    final notes = store.notes
        .where((n) => q.isEmpty || n.title.toLowerCase().contains(q) || n.content.toLowerCase().contains(q))
        .toList();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(onPressed: widget.onOpenMenu, icon: const Icon(Icons.menu_rounded)),
        title: Text(store.tr('خزنة المعرفة', 'Knowledge Vault')),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddNote,
        icon: const Icon(Icons.note_add_rounded),
        label: Text(store.tr('ملاحظة', 'Note')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        children: [
          TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search_rounded),
              hintText: store.tr('بحث في الملاحظات...', 'Search notes...'),
            ),
          ),
          const SizedBox(height: 12),
          if (notes.isEmpty)
            EmptyStateCard(
              icon: Icons.description_outlined,
              title: store.tr('لا توجد ملاحظات', 'No notes found'),
              subtitle: store.tr('احفظ أفكارك ومراجعك التقنية في مكان واحد.', 'Store your ideas and technical references in one place.'),
            )
          else
            ...notes.map((n) => Padding(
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
                                child: Text(n.title,
                                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: p.textPrimary)),
                              ),
                              IconButton(
                                icon: Icon(
                                  n.pinnedToDashboard ? Icons.push_pin_rounded : Icons.push_pin_outlined,
                                  size: 18,
                                  color: n.pinnedToDashboard ? p.primaryAccent : p.textMuted,
                                ),
                                onPressed: () => store.toggleNotePin(n.id),
                              ),
                              IconButton(
                                icon: Icon(
                                  n.favorite ? Icons.star_rounded : Icons.star_outline_rounded,
                                  size: 18,
                                  color: n.favorite ? p.warning : p.textMuted,
                                ),
                                onPressed: () => store.toggleNoteFav(n.id),
                              ),
                              IconButton(
                                icon: Icon(Icons.delete_outline_rounded, size: 18, color: p.textMuted),
                                onPressed: () => store.deleteNote(n.id),
                              ),
                            ],
                          ),
                          if (n.content.isNotEmpty)
                            Text(n.content, style: TextStyle(color: p.textSecondary, fontSize: 13)),
                        ],
                      ),
                    ),
                  ),
                )),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 7. Home Management (Plants, Maintenance, Shopping)
// ---------------------------------------------------------------------------
class HomeMgmtScreen extends StatelessWidget {
  const HomeMgmtScreen({super.key, required this.store, required this.onOpenMenu});
  final HubStore store;
  final VoidCallback onOpenMenu;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final today = DateUtil.todayISO();

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(onPressed: onOpenMenu, icon: const Icon(Icons.menu_rounded)),
        title: Text(store.tr('إدارة المنزل', 'Home Management')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        children: [
          SectionHeader(title: store.tr('النباتات والري', 'Plants & Watering')),
          if (store.plants.isEmpty)
            Card(child: Padding(padding: const EdgeInsets.all(14), child: Text(store.tr('لا توجد نباتات مسجلة.', 'No plants added.'), style: TextStyle(color: p.textSecondary))))
          else
            ...store.plants.map((pl) {
              final nextDate = DateUtil.addDaysISO(pl.lastWateredDate, pl.wateringIntervalDays);
              final due = nextDate.compareTo(today) <= 0;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: Icon(Icons.local_florist_rounded, color: due ? p.warning : p.tealAccent),
                    title: Text(pl.name, style: TextStyle(fontWeight: FontWeight.w600, color: p.textPrimary)),
                    subtitle: Text(
                      due
                          ? store.tr('يحتاج للري الآن!', 'Watering due now!')
                          : '${store.tr('الري القادم', 'Next water')}: $nextDate',
                      style: TextStyle(fontSize: 12, color: due ? p.warning : p.textSecondary),
                    ),
                    trailing: FilledButton.tonal(
                      onPressed: () => store.waterPlantToday(pl.id),
                      child: Text(store.tr('رويت اليوم', 'Watered')),
                    ),
                  ),
                ),
              );
            }),
          const SizedBox(height: 16),
          SectionHeader(
            title: store.tr('قائمة المشتريات', 'Shopping List'),
            trailing: IconButton(
              icon: const Icon(Icons.add_circle_outline_rounded),
              onPressed: () async {
                final ctrl = TextEditingController();
                await showDialog<void>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(store.tr('إضافة غرض', 'Add item')),
                    content: TextField(controller: ctrl, autofocus: true),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: Text(store.tr('إلغاء', 'Cancel'))),
                      FilledButton(
                        onPressed: () {
                          if (ctrl.text.trim().isNotEmpty) store.addShoppingItem(ctrl.text);
                          Navigator.pop(ctx);
                        },
                        child: Text(store.tr('إضافة', 'Add')),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          ...store.shoppingItems.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Card(
                  child: CheckboxListTile(
                    value: item.checked,
                    activeColor: p.tealAccent,
                    onChanged: (_) => store.toggleShoppingItem(item.id),
                    title: Text(
                      item.name,
                      style: TextStyle(
                        decoration: item.checked ? TextDecoration.lineThrough : null,
                        color: item.checked ? p.textMuted : p.textPrimary,
                      ),
                    ),
                    subtitle: Text(item.quantity, style: TextStyle(fontSize: 11, color: p.textSecondary)),
                  ),
                ),
              )),
          const SizedBox(height: 16),
          SectionHeader(title: store.tr('الصيانة الدورية', 'Maintenance')),
          ...store.maintenance.map((m) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: CheckboxListTile(
                    value: m.status == 'done',
                    activeColor: p.tealAccent,
                    onChanged: (_) => store.toggleMaintenanceDone(m.id),
                    title: Text(m.title, style: TextStyle(fontWeight: FontWeight.w600, color: p.textPrimary)),
                    subtitle: Text('${m.appliance} • ${m.dueDate}', style: TextStyle(fontSize: 11, color: p.textSecondary)),
                  ),
                ),
              )),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 8. Calendar
// ---------------------------------------------------------------------------
class CalendarScreen extends StatelessWidget {
  const CalendarScreen({super.key, required this.store, required this.onOpenMenu});
  final HubStore store;
  final VoidCallback onOpenMenu;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final items = <({String date, String title, String tag, Color color})>[];
    for (final e in store.events) {
      items.add((date: e.date, title: e.time.isNotEmpty ? '${e.time} • ${e.title}' : e.title, tag: 'Event', color: p.primaryAccent));
    }
    for (final t in store.tasks.where((t) => !t.completed && t.dueDate.isNotEmpty)) {
      items.add((date: t.dueDate, title: t.title, tag: 'Task', color: p.tealAccent));
    }
    for (final b in store.bills.where((b) => !b.paid)) {
      items.add((date: b.dueDate, title: b.title, tag: 'Bill', color: p.warning));
    }
    items.sort((a, b) => a.date.compareTo(b.date));

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(onPressed: onOpenMenu, icon: const Icon(Icons.menu_rounded)),
        title: Text(store.tr('التقويم الموحد', 'Integrated Calendar')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        children: items.isEmpty
            ? [
                EmptyStateCard(
                  icon: Icons.calendar_month_rounded,
                  title: store.tr('التقويم فارغ حالياً', 'Calendar is clear'),
                  subtitle: store.tr('تظهر هنا تلقائياً المهام والفواتير والمواعيد القادمة.',
                      'Upcoming tasks, bills, and events appear here automatically.'),
                ),
              ]
            : items.map((it) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Card(
                    child: ListTile(
                      leading: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(color: it.color, shape: BoxShape.circle),
                      ),
                      title: Text(it.title, style: TextStyle(color: p.textPrimary, fontWeight: FontWeight.w600)),
                      subtitle: Text(it.date, style: TextStyle(color: p.textSecondary, fontSize: 12)),
                      trailing: Chip(
                        label: Text(it.tag, style: const TextStyle(fontSize: 10)),
                        padding: EdgeInsets.zero,
                      ),
                    ),
                  ),
                )).toList(),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 9. Settings (5 Themes, Language, Currency, Backup/Restore, Sync Info)
// ---------------------------------------------------------------------------
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.store, required this.onOpenMenu});
  final HubStore store;
  final VoidCallback onOpenMenu;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(onPressed: onOpenMenu, icon: const Icon(Icons.menu_rounded)),
        title: Text(store.tr('الإعدادات', 'Settings')),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        children: [
          SectionHeader(title: store.tr('المظهر والثيمات (مستوحى من Habit360)', 'Appearance (Habit360 5 Themes)')),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AppThemeMode.values.map((m) {
                  final pal = AppPalette.of(m);
                  final selected = store.themeMode == m;
                  return ChoiceChip(
                    selected: selected,
                    onSelected: (_) => store.setTheme(m),
                    avatar: CircleAvatar(backgroundColor: pal.tealAccent, radius: 7),
                    label: Text(m.label(store.isAr)),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 14),
          SectionHeader(title: store.tr('التفضيلات العامة', 'Preferences')),
          Card(
            child: Column(
              children: [
                SwitchListTile(
                  title: Text(store.tr('اللغة العربية (RTL)', 'Arabic Language (RTL)')),
                  value: store.isAr,
                  onChanged: (_) => store.toggleLanguage(),
                ),
                const Divider(height: 1),
                SwitchListTile(
                  title: Text(store.tr('وضع الخصوصية (إخفاء المبالغ)', 'Privacy Mode (Hide Amounts)')),
                  value: store.privacyMode,
                  onChanged: (_) => store.togglePrivacy(),
                ),
                const Divider(height: 1),
                ListTile(
                  title: Text(store.tr('العملة الافتراضية', 'Currency')),
                  trailing: DropdownButton<String>(
                    value: store.currency,
                    underline: const SizedBox.shrink(),
                    items: ['EGP', 'USD', 'EUR', 'SAR']
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) store.setCurrency(v);
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SectionHeader(title: store.tr('النسخ الاحتياطي والمزامنة', 'Backup & Sync Readiness')),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.cloud_done_outlined, color: p.tealAccent),
                  title: Text(store.tr('سجل عمليات المزامنة المحلي', 'Local Sync Operation Log')),
                  subtitle: Text(
                    '${store.syncOps.length} ops • Device: ${store.deviceId}',
                    style: TextStyle(fontSize: 12, color: p.textSecondary),
                  ),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.copy_rounded),
                  title: Text(store.tr('نسخ نسخة احتياطية JSON', 'Copy JSON Backup')),
                  subtitle: Text(store.lastBackupAt ?? store.tr('لم يتم إنشاء نسخة بعد', 'No backup yet'),
                      style: TextStyle(fontSize: 11, color: p.textSecondary)),
                  onTap: () async {
                    final jsonStr = await store.exportBackupString();
                    await Clipboard.setData(ClipboardData(text: jsonStr));
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(store.tr('تم نسخ النسخة الاحتياطية إلى الحافظة', 'Backup JSON copied to clipboard'))),
                      );
                    }
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.restore_rounded),
                  title: Text(store.tr('استعادة من JSON بالحافظة', 'Restore JSON from Clipboard')),
                  onTap: () async {
                    final data = await Clipboard.getData(Clipboard.kTextPlain);
                    final ok = data?.text != null && await store.importBackupString(data!.text!);
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(ok
                              ? store.tr('تمت الاستعادة بنجاح', 'Backup restored successfully')
                              : store.tr('بيانات JSON غير صالحة', 'Invalid backup JSON')),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          SectionHeader(title: store.tr('إدارة البيانات', 'Data Management')),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.auto_awesome_rounded, color: p.primaryAccent),
                  title: Text(store.tr('تحميل بيانات تجريبية', 'Load Sample Data')),
                  onTap: store.loadSampleData,
                ),
                const Divider(height: 1),
                ListTile(
                  leading: Icon(Icons.delete_forever_rounded, color: p.danger),
                  title: Text(store.tr('مسح جميع البيانات', 'Clear All Data'), style: TextStyle(color: p.danger)),
                  onTap: () async {
                    final confirm = await showDialog<bool>(
                      context: context,
                      builder: (ctx) => AlertDialog(
                        title: Text(store.tr('تأكيد المسح', 'Confirm Clear')),
                        content: Text(store.tr('هل تريد مسح جميع البيانات المحلية؟', 'Delete all local data?')),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(store.tr('إلغاء', 'Cancel'))),
                          FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(store.tr('مسح', 'Clear'))),
                        ],
                      ),
                    );
                    if (confirm == true) await store.clearAllData();
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Center(
            child: Text(
              'Do7a Hub v1.0.0+1 • Android & Web Ready',
              style: TextStyle(fontSize: 12, color: p.textMuted),
            ),
          ),
        ],
      ),
    );
  }
}
