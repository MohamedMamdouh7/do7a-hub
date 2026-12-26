import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../core/data/hub_store.dart';
import '../core/models/hub_summaries.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/money.dart';

/// Compact 30-day trend bar chart for synced sibling app snapshots.
class SnapshotTrendCard extends StatelessWidget {
  const SnapshotTrendCard({
    super.key,
    required this.title,
    required this.snapshots,
    required this.valueSelector,
    required this.color,
    this.unit = '',
  });

  final String title;
  final List<HubDailySnapshot> snapshots;
  final int? Function(HubDailySnapshot s) valueSelector;
  final Color color;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final pts = snapshots
        .map((s) => (date: s.date, val: valueSelector(s)))
        .where((e) => e.val != null)
        .toList();
    if (pts.isEmpty) return const SizedBox.shrink();

    final recent = pts.length > 14 ? pts.sublist(pts.length - 14) : pts;
    final maxVal = recent.fold<int>(1, (m, e) => e.val!.abs() > m ? e.val!.abs() : m);

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: p.textPrimary),
                  ),
                ),
                Text(
                  '${recent.last.val}$unit',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: color),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 44,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: recent.map((pt) {
                  final ratio = (pt.val!.abs() / maxVal).clamp(0.12, 1.0);
                  return Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 2),
                      child: Container(
                        height: ratio * 40,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: pt.date == recent.last.date ? 1.0 : 0.55),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(recent.first.date.substring(5), style: TextStyle(fontSize: 9, color: p.textMuted)),
                Text(recent.last.date.substring(5), style: TextStyle(fontSize: 9, color: p.textMuted)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Global Search bottom sheet searching across tasks, notes, subjects, flashcards, events, and home items.
Future<void> showGlobalSearchSheet(
  BuildContext context,
  HubStore store, {
  required void Function(int moduleIndex) onNavigate,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: context.palette.cardBg,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => _GlobalSearchBody(store: store, onNavigate: onNavigate),
  );
}

class _GlobalSearchBody extends StatefulWidget {
  const _GlobalSearchBody({required this.store, required this.onNavigate});
  final HubStore store;
  final void Function(int moduleIndex) onNavigate;

  @override
  State<_GlobalSearchBody> createState() => _GlobalSearchBodyState();
}

class _GlobalSearchBodyState extends State<_GlobalSearchBody> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final store = widget.store;
    final q = _query.trim().toLowerCase();

    final hits = <({String title, String sub, IconData icon, int tab})>[];
    if (q.isNotEmpty) {
      for (final t in store.tasks) {
        if (t.title.toLowerCase().contains(q) || t.notes.toLowerCase().contains(q)) {
          hits.add((title: t.title, sub: store.tr('مهمة', 'Task'), icon: Icons.check_circle_outline_rounded, tab: 1));
        }
      }
      for (final g in store.goals) {
        if (g.title.toLowerCase().contains(q)) {
          hits.add((title: g.title, sub: store.tr('هدف', 'Goal'), icon: Icons.flag_outlined, tab: 1));
        }
      }
      for (final n in store.notes) {
        if (n.title.toLowerCase().contains(q) || n.content.toLowerCase().contains(q)) {
          hits.add((title: n.title, sub: store.tr('ملاحظة', 'Note'), icon: Icons.description_outlined, tab: 5));
        }
      }
      for (final s in store.subjects) {
        if (s.name.toLowerCase().contains(q) || s.nameAr.toLowerCase().contains(q) || s.courseName.toLowerCase().contains(q)) {
          hits.add((title: store.isAr ? s.nameAr : s.name, sub: store.tr('مادة', 'Subject'), icon: Icons.school_rounded, tab: 4));
        }
      }
      for (final c in store.flashcards) {
        if (c.front.toLowerCase().contains(q) || c.back.toLowerCase().contains(q)) {
          hits.add((title: c.front, sub: store.tr('بطاقة SM-2', 'Flashcard'), icon: Icons.style_outlined, tab: 4));
        }
      }
      for (final e in store.events) {
        if (e.title.toLowerCase().contains(q)) {
          hits.add((title: e.title, sub: e.date, icon: Icons.event_outlined, tab: 7));
        }
      }
      for (final i in store.shoppingItems) {
        if (i.name.toLowerCase().contains(q)) {
          hits.add((title: i.name, sub: store.tr('مشتريات', 'Shopping'), icon: Icons.shopping_basket_outlined, tab: 6));
        }
      }
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(18, 16, 18, MediaQuery.of(context).viewInsets.bottom + 24),
      child: SizedBox(
        height: 420,
        child: Column(
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: p.divider, borderRadius: BorderRadius.circular(2)),
            ),
            const SizedBox(height: 14),
            TextField(
              autofocus: true,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search_rounded),
                hintText: store.tr('ابحث في المهام، الملاحظات، المواد...', 'Search tasks, notes, subjects...'),
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: q.isEmpty
                  ? Center(
                      child: Text(
                        store.tr('اكتب كلمة للبحث الشامل داخل Do7a Hub', 'Type to search across Do7a Hub'),
                        style: TextStyle(color: p.textSecondary, fontSize: 13),
                      ),
                    )
                  : hits.isEmpty
                      ? Center(
                          child: Text(
                            store.tr('لا توجد نتائج مطابقة', 'No matching results'),
                            style: TextStyle(color: p.textSecondary, fontSize: 13),
                          ),
                        )
                      : ListView.builder(
                          itemCount: hits.length,
                          itemBuilder: (ctx, i) {
                            final h = hits[i];
                            return ListTile(
                              leading: Icon(h.icon, color: p.tealAccent),
                              title: Text(h.title, maxLines: 1, overflow: TextOverflow.ellipsis),
                              subtitle: Text(h.sub, style: TextStyle(fontSize: 11, color: p.textMuted)),
                              onTap: () {
                                Navigator.pop(ctx);
                                widget.onNavigate(h.tab);
                              },
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Shareable Weekly Review digest pulling stats from all 4 apps.
Future<void> showWeeklyReviewSheet(BuildContext context, HubStore store) async {
  final p = context.palette;
  final today = DateUtil.todayISO();
  final weekAgo = DateUtil.addDaysISO(today, -6);

  final doneTasksWeek = store.tasks
      .where((t) => t.completed && (t.completedAt?.substring(0, 10) ?? t.dueDate).compareTo(weekAgo) >= 0)
      .length;
  final studyMinsWeek = store.studySessions
      .where((s) => s.date.compareTo(weekAgo) >= 0)
      .fold<int>(0, (sum, s) => sum + s.durationMinutes);
  final fin = store.myFinanceSummary;
  final hab = store.habits360Summary;
  final cm = store.cardMemoSummary;
  final kn = store.do7aKnowledgeSummary;

  final summaryText = StringBuffer()
    ..writeln('Do7a Hub — Weekly Review ($weekAgo → $today)')
    ..writeln('• Tasks completed: $doneTasksWeek')
    ..writeln('• Study time: ${studyMinsWeek}m')
    ..writeln(fin != null
        ? '• My Finance Net: ${Money.formatMinor(fin.netBalanceMinor, currency: fin.currency, privacyHidden: store.privacyMode)} (${fin.savingsRatePct}% savings)'
        : '• My Finance: not synced')
    ..writeln(hab != null
        ? '• Habits360: ${hab.completionPct}% today | Best streak: ${hab.bestStreak}d'
        : '• Habits360: not synced')
    ..writeln(cm != null
        ? '• CardMemo: ${cm.wordsToday} words today | ${cm.weeklyTotalItems} weekly items'
        : '• CardMemo: not synced')
    ..writeln(kn != null
        ? '• Do7a Knowledge: ${kn.totalNotes} notes (+${kn.notesToday} today) | ${kn.dueCards} due'
        : '• Do7a Knowledge: not synced');

  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: p.cardBg,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    builder: (ctx) => Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(color: p.divider, borderRadius: BorderRadius.circular(2)),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            store.tr('المراجعة الأسبوعية', 'Weekly Review'),
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: p.textPrimary),
          ),
          const SizedBox(height: 4),
          Text('$weekAgo → $today', style: TextStyle(fontSize: 12, color: p.textMuted)),
          const SizedBox(height: 14),
          _ReviewRow(icon: Icons.check_circle_rounded, color: p.tealAccent, label: store.tr('مهام مكتملة', 'Tasks done'), value: '$doneTasksWeek'),
          _ReviewRow(icon: Icons.school_rounded, color: p.primaryAccent, label: store.tr('وقت المذاكرة', 'Study time'), value: '${studyMinsWeek}m'),
          _ReviewRow(
            icon: Icons.account_balance_wallet_rounded,
            color: p.tealAccent,
            label: 'My Finance',
            value: fin != null
                ? Money.formatMinor(fin.netBalanceMinor, currency: fin.currency, privacyHidden: store.privacyMode)
                : store.tr('غير مرتبط', '—'),
          ),
          _ReviewRow(
            icon: Icons.track_changes_rounded,
            color: p.primaryAccent,
            label: 'Habits360',
            value: hab != null ? '${hab.completionPct}% • 🔥${hab.bestStreak}d' : '—',
          ),
          _ReviewRow(
            icon: Icons.style_rounded,
            color: p.warning,
            label: 'CardMemo',
            value: cm != null ? '${cm.weeklyTotalItems} ${store.tr('عنصر', 'items')}' : '—',
          ),
          _ReviewRow(
            icon: Icons.auto_stories_rounded,
            color: p.tealAccent,
            label: 'Do7a Knowledge',
            value: kn != null ? '${kn.totalNotes} ${store.tr('ملاحظة', 'notes')}' : '—',
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            icon: const Icon(Icons.copy_rounded, size: 18),
            label: Text(store.tr('نسخ الملخص للمشاركة', 'Copy Digest')),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: summaryText.toString()));
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text(store.tr('تم نسخ ملخص الأسبوع للحافظة', 'Weekly digest copied'))),
                );
              }
            },
          ),
        ],
      ),
    ),
  );
}

class _ReviewRow extends StatelessWidget {
  const _ReviewRow({required this.icon, required this.color, required this.label, required this.value});
  final IconData icon;
  final Color color;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(color: color.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.textPrimary))),
          Text(value, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: color)),
        ],
      ),
    );
  }
}
