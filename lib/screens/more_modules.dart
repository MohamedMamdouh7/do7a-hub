import 'dart:async';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import '../core/data/hub_store.dart';
import '../core/models/models.dart';
import '../core/theme/app_theme.dart';
import '../core/utils/money.dart';
import '../widgets/common.dart';
import '../widgets/curved_tab_header.dart';
import '../widgets/search_and_review.dart';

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

class _LearningScreenState extends State<LearningScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 3, vsync: this);
  String? _revealedCardId;
  String? _timerSubjectId;
  int _timerSeconds = 0;
  Timer? _studyTimer;

  @override
  void initState() {
    super.initState();
    _tabs.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _studyTimer?.cancel();
    _tabs.dispose();
    super.dispose();
  }

  void _toggleTrackTimer(SubjectRecord sub) {
    if (_timerSubjectId == sub.id) {
      _studyTimer?.cancel();
      final mins = (_timerSeconds / 60).ceil().clamp(1, 720);
      widget.store.addStudySession(
        subjectId: sub.id,
        topic: widget.store.tr('مؤقت مذاكرة مباشر', 'Live study timer'),
        minutes: mins,
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(widget.store.tr('تم تسجيل $mins دقيقة للمسار', 'Logged ${mins}m to track'))),
        );
      }
      setState(() {
        _timerSubjectId = null;
        _timerSeconds = 0;
      });
    } else {
      _studyTimer?.cancel();
      setState(() {
        _timerSubjectId = sub.id;
        _timerSeconds = 0;
      });
      _studyTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() => _timerSeconds++);
      });
    }
  }

  Future<void> _showSessionHistory(SubjectRecord sub) async {
    final p = context.palette;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.cardBg,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (ctx) => ListenableBuilder(
        listenable: widget.store,
        builder: (ctx, _) {
          final list = widget.store.studySessions.where((s) => s.subjectId == sub.id).toList();
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '${widget.store.tr('سجل الجلسات', 'Session History')} • ${widget.store.isAr ? sub.nameAr : sub.name}',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: p.textPrimary),
                ),
                const SizedBox(height: 10),
                if (list.isEmpty)
                  Padding(
                    padding: const EdgeInsets.all(14),
                    child: Text(widget.store.tr('لا توجد جلسات مسجلة بعد.', 'No sessions logged yet.'), style: TextStyle(color: p.textSecondary)),
                  )
                else
                  Flexible(
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: list.length,
                      itemBuilder: (ctx, i) {
                        final s = list[i];
                        return ListTile(
                          dense: true,
                          leading: Icon(Icons.schedule_rounded, color: p.tealAccent, size: 18),
                          title: Text('${s.durationMinutes}m • ${s.topic}'),
                          subtitle: Text(s.date, style: TextStyle(fontSize: 11, color: p.textMuted)),
                          trailing: IconButton(
                            icon: Icon(Icons.delete_outline_rounded, size: 18, color: p.danger),
                            onPressed: () => widget.store.deleteStudySession(s.id),
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showAddSubject() async {
    final nameCtrl = TextEditingController();
    final courseCtrl = TextEditingController();
    final hoursCtrl = TextEditingController(text: '20');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(widget.store.tr('مادة / مسار جديد', 'New Subject')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameCtrl, autofocus: true, decoration: InputDecoration(labelText: widget.store.tr('الاسم', 'Name'))),
            const SizedBox(height: 8),
            TextField(controller: courseCtrl, decoration: InputDecoration(labelText: widget.store.tr('الكورس (اختياري)', 'Course (optional)'))),
            const SizedBox(height: 8),
            TextField(
              controller: hoursCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: widget.store.tr('الوقت المستهدف (ساعات)', 'Target Hours'),
                suffixText: widget.store.tr('ساعة', 'h'),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(widget.store.tr('إلغاء', 'Cancel'))),
          FilledButton(
            onPressed: () {
              final target = double.tryParse(hoursCtrl.text.trim()) ?? 20;
              if (nameCtrl.text.trim().isNotEmpty) {
                widget.store.addSubject(
                  name: nameCtrl.text,
                  courseName: courseCtrl.text,
                  targetHours: target > 0 ? target : 1,
                );
              }
              Navigator.pop(ctx);
            },
            child: Text(widget.store.tr('إضافة', 'Add')),
          ),
        ],
      ),
    );
  }

  Future<void> _showEditSubject(SubjectRecord sub) async {
    final nameCtrl = TextEditingController(text: widget.store.isAr ? sub.nameAr : sub.name);
    final courseCtrl = TextEditingController(text: sub.courseName);
    final targetCtrl = TextEditingController(text: sub.targetHours.toStringAsFixed(sub.targetHours % 1 == 0 ? 0 : 1));
    final completedCtrl = TextEditingController(text: sub.completedHours.toStringAsFixed(sub.completedHours % 1 == 0 ? 0 : 1));
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(widget.store.tr('تعديل المسار', 'Edit Track')),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, autofocus: true, decoration: InputDecoration(labelText: widget.store.tr('الاسم', 'Name'))),
              const SizedBox(height: 8),
              TextField(controller: courseCtrl, decoration: InputDecoration(labelText: widget.store.tr('الكورس (اختياري)', 'Course (optional)'))),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: targetCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(labelText: widget.store.tr('المستهدف (س)', 'Target (h)')),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: TextField(
                      controller: completedCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      decoration: InputDecoration(labelText: widget.store.tr('المنجز (س)', 'Done (h)')),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _confirmDeleteSubject(sub);
            },
            style: TextButton.styleFrom(foregroundColor: context.palette.danger),
            child: Text(widget.store.tr('حذف', 'Delete')),
          ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(widget.store.tr('إلغاء', 'Cancel'))),
          FilledButton(
            onPressed: () {
              final target = double.tryParse(targetCtrl.text.trim()) ?? sub.targetHours;
              final completed = double.tryParse(completedCtrl.text.trim()) ?? sub.completedHours;
              widget.store.updateSubject(
                id: sub.id,
                name: nameCtrl.text,
                courseName: courseCtrl.text,
                targetHours: target > 0 ? target : 1,
                completedHours: completed >= 0 ? completed : 0,
              );
              Navigator.pop(ctx);
            },
            child: Text(widget.store.tr('حفظ', 'Save')),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeleteSubject(SubjectRecord sub) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(widget.store.tr('حذف المسار؟', 'Delete Track?')),
        content: Text(
          widget.store.tr(
            'هل تريد حذف "${widget.store.isAr ? sub.nameAr : sub.name}" من المسارات؟',
            'Remove "${sub.name}" from your learning tracks?',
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
      await widget.store.deleteSubject(sub.id);
    }
  }

  Future<void> _showCustomSessionDialog(SubjectRecord sub) async {
    final minCtrl = TextEditingController(text: '45');
    final topicCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(widget.store.tr('تسجيل جلسة مذاكرة', 'Log Study Session')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: minCtrl,
              autofocus: true,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: widget.store.tr('المدة بالدقائق', 'Duration (minutes)')),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: topicCtrl,
              decoration: InputDecoration(labelText: widget.store.tr('الموضوع (اختياري)', 'Topic (optional)')),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(widget.store.tr('إلغاء', 'Cancel'))),
          FilledButton(
            onPressed: () {
              final mins = int.tryParse(minCtrl.text.trim()) ?? 0;
              if (mins > 0) {
                widget.store.addStudySession(
                  subjectId: sub.id,
                  topic: topicCtrl.text.trim().isEmpty
                      ? widget.store.tr('جلسة دراسة', 'Study session')
                      : topicCtrl.text.trim(),
                  minutes: mins,
                );
              }
              Navigator.pop(ctx);
            },
            child: Text(widget.store.tr('تسجيل', 'Log')),
          ),
        ],
      ),
    );
  }

  Future<void> _showAddCard() async {
    final frontCtrl = TextEditingController();
    final backCtrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(widget.store.tr('بطاقة مراجعة جديدة', 'New Flashcard')),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: frontCtrl, autofocus: true, decoration: InputDecoration(labelText: widget.store.tr('السؤال', 'Front'))),
            const SizedBox(height: 8),
            TextField(controller: backCtrl, maxLines: 2, decoration: InputDecoration(labelText: widget.store.tr('الإجابة', 'Back'))),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(widget.store.tr('إلغاء', 'Cancel'))),
          FilledButton(
            onPressed: () {
              if (frontCtrl.text.trim().isNotEmpty && backCtrl.text.trim().isNotEmpty) {
                final subId = widget.store.subjects.isNotEmpty ? widget.store.subjects.first.id : 'general';
                widget.store.addFlashcard(subjectId: subId, front: frontCtrl.text, back: backCtrl.text);
              }
              Navigator.pop(ctx);
            },
            child: Text(widget.store.tr('إضافة', 'Add')),
          ),
        ],
      ),
    );
  }

  Future<void> _openSibling(String appKey, String displayName) async {
    final ok = await widget.store.launchSiblingApp(appKey);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.store.tr(
            'اضبط اسم حزمة $displayName من الإعدادات',
            'Configure $displayName package in Settings',
          )),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final store = widget.store;
    final today = DateUtil.todayISO();
    final dueCards = store.flashcards.where((c) => c.nextReviewDate.compareTo(today) <= 0).toList();
    final cm = store.cardMemoSummary;
    final kn = store.do7aKnowledgeSummary;

    return Scaffold(
      floatingActionButton: _tabs.index == 2
          ? Padding(
              padding: EdgeInsets.only(bottom: MediaQuery.of(context).size.width >= 900 ? 0 : 84),
              child: FloatingActionButton.extended(
                onPressed: _showAddSubject,
                icon: const Icon(Icons.add_rounded),
                label: Text(store.tr('مادة', 'Subject')),
              ),
            )
          : null,
      body: Column(
        children: [
          CurvedTabHeader(
            title: store.tr('التعلم', 'Learning'),
            subtitle: store.tr('الإنجليزي، المعرفة والمسارات', 'English, Knowledge & Tracks'),
            onOpenMenu: widget.onOpenMenu,
            actions: [
              IconButton(
                tooltip: store.tr('بطاقة جديدة', 'New Flashcard'),
                onPressed: _showAddCard,
                style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.12)),
                icon: const Icon(Icons.style_outlined),
              ),
            ],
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
                  Tab(text: store.tr('إنجليزي', 'English')),
                  Tab(text: store.tr('المعرفة', 'Knowledge')),
                  Tab(text: store.tr('المسارات', 'Tracks')),
                ],
              ),
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabs,
              children: [
                // Tab 0: English (CardMemo)
                ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 115),
                  children: [
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            p.warning.withValues(alpha: 0.20),
                            p.cardBg,
                            p.primaryAccent.withValues(alpha: 0.12),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(color: p.warning.withValues(alpha: 0.35)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.menu_book_rounded, color: p.warning, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  store.tr('قراءات الإنجليزي', 'English Readings'),
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: p.textPrimary),
                                ),
                              ),
                              if (cm != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: p.warning.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    cm.date,
                                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: p.warning),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (cm == null)
                            Text(
                              store.tr(
                                'بانتظار cardmemo_summary.json من مجلد Do7aHubSync لعرض إحصائيات الكلمات والفيديوهات والقواعد.',
                                'Waiting for cardmemo_summary.json from Do7aHubSync for daily words, videos, and grammar stats.',
                              ),
                              style: TextStyle(fontSize: 12, color: p.textSecondary),
                            )
                          else ...[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _MiniStat(label: store.tr('كلمات', 'Words'), value: '${cm.wordsToday}', color: p.tealAccent),
                                _MiniStat(label: store.tr('فيديو', 'Videos'), value: '${cm.videosToday}', color: p.primaryAccent),
                                _MiniStat(label: store.tr('قواعد', 'Grammar'), value: '${cm.grammarToday}', color: p.warning),
                                _MiniStat(label: store.tr('وقت', 'Time'), value: '${cm.reviewMinutesToday}m', color: p.textPrimary),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              store.tr('إجمالي الأسبوع: ${cm.weeklyTotalItems} عنصر', 'Weekly total: ${cm.weeklyTotalItems} items'),
                              style: TextStyle(fontSize: 11, color: p.textSecondary, fontWeight: FontWeight.w600),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: FilledButton.tonalIcon(
                              onPressed: () => _openSibling('cardmemo', 'CardMemo'),
                              icon: const Icon(Icons.open_in_new_rounded, size: 16),
                              label: Text(store.tr('فتح CardMemo', 'Open CardMemo')),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (store.snapshots.any((s) => s.cardMemoWords != null))
                      SnapshotTrendCard(
                        title: store.tr('تطور كلمات الإنجليزي', 'English Words Trend'),
                        snapshots: store.snapshots,
                        valueSelector: (s) => s.cardMemoWords,
                        color: p.warning,
                        unit: store.tr(' كلمة', 'w'),
                      ),
                  ],
                ),

                // Tab 1: Knowledge (Do7a Knowledge)
                ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 115),
                  children: [
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(18),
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
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(color: p.tealAccent.withValues(alpha: 0.35)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(Icons.auto_stories_rounded, color: p.tealAccent, size: 20),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Do7a Knowledge',
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: p.textPrimary),
                                ),
                              ),
                              if (kn != null)
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                  decoration: BoxDecoration(
                                    color: p.tealAccent.withValues(alpha: 0.18),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: Text(
                                    kn.date,
                                    style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: p.tealAccent),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          if (kn == null)
                            Text(
                              store.tr(
                                'بانتظار do7a_knowledge_summary.json من مجلد Do7aHubSync لعرض إحصائيات الملاحظات والمسارات والبطاقات.',
                                'Waiting for do7a_knowledge_summary.json from Do7aHubSync for notes, tracks, and due cards stats.',
                              ),
                              style: TextStyle(fontSize: 12, color: p.textSecondary),
                            )
                          else ...[
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _MiniStat(label: store.tr('ملاحظات', 'Notes'), value: '${kn.totalNotes}', color: p.tealAccent),
                                _MiniStat(label: store.tr('اليوم', 'Today'), value: '${kn.notesToday}', color: p.primaryAccent),
                                _MiniStat(label: store.tr('مسارات', 'Tracks'), value: '${kn.tracksCount}', color: p.warning),
                                _MiniStat(label: store.tr('للمراجعة', 'Due'), value: '${kn.dueCards}', color: p.textPrimary),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Text(
                              store.tr('مذاكرة اليوم: ${kn.studyMinutesToday} دقيقة', 'Study today: ${kn.studyMinutesToday}m'),
                              style: TextStyle(fontSize: 11, color: p.textSecondary, fontWeight: FontWeight.w600),
                            ),
                          ],
                          const SizedBox(height: 12),
                          Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: FilledButton.tonalIcon(
                              onPressed: () => _openSibling('knowledge', 'Do7a Knowledge'),
                              icon: const Icon(Icons.open_in_new_rounded, size: 16),
                              label: Text(store.tr('فتح Do7a Knowledge', 'Open Do7a Knowledge')),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (store.snapshots.any((s) => s.knowledgeNotes != null))
                      SnapshotTrendCard(
                        title: store.tr('نمو قاعدة المعرفة', 'Knowledge Notes Trend'),
                        snapshots: store.snapshots,
                        valueSelector: (s) => s.knowledgeNotes,
                        color: p.tealAccent,
                        unit: store.tr(' ملاحظة', 'n'),
                      ),
                  ],
                ),

                // Tab 2: Tracks & Local SM-2 Flashcards
                ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 115),
                  children: [
                    SectionHeader(
                      title: '${store.tr('مراجعة البطاقات (SM-2)', 'Flashcards Review (SM-2)')} (${dueCards.length})',
                      trailing: IconButton(icon: const Icon(Icons.add_circle_outline_rounded), onPressed: _showAddCard),
                    ),
                    if (dueCards.isEmpty)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Text(
                            store.tr('أحسنت! لا توجد بطاقات مستحقة اليوم.', 'All caught up! No cards due today.'),
                            style: TextStyle(color: p.textSecondary),
                          ),
                        ),
                      )
                    else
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
                    const SizedBox(height: 18),
                    SectionHeader(title: store.tr('المسارات والمواد', 'Subjects')),
                    if (store.subjects.isEmpty)
                      EmptyStateCard(
                        icon: Icons.menu_book_rounded,
                        title: store.tr('لا توجد مواد بعد', 'No subjects yet'),
                        subtitle: store.tr('أضف مادة جديدة من الزر بالأسفل.', 'Tap Subject below to add a study track.'),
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
                                        '${sub.completedHours.toStringAsFixed(1)} / ${sub.targetHours.toStringAsFixed(sub.targetHours % 1 == 0 ? 0 : 1)}h',
                                        style: TextStyle(fontWeight: FontWeight.w700, color: p.tealAccent, fontSize: 12),
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        iconSize: 18,
                                        tooltip: store.tr('تعديل', 'Edit'),
                                        icon: Icon(Icons.edit_outlined, color: p.textSecondary),
                                        onPressed: () => _showEditSubject(sub),
                                      ),
                                      IconButton(
                                        visualDensity: VisualDensity.compact,
                                        iconSize: 18,
                                        tooltip: store.tr('حذف', 'Delete'),
                                        icon: Icon(Icons.delete_outline_rounded, color: p.textMuted),
                                        onPressed: () => _confirmDeleteSubject(sub),
                                      ),
                                    ],
                                  ),
                                  if (sub.courseName.isNotEmpty) ...[
                                    const SizedBox(height: 4),
                                    Text(sub.courseName, style: TextStyle(fontSize: 12, color: p.textSecondary)),
                                  ],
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
                                  const SizedBox(height: 4),
                                  () {
                                    final remHrs = (sub.targetHours - sub.completedHours).clamp(0.0, 9999.0);
                                    return Text(
                                      remHrs <= 0
                                          ? store.tr('مكتمل 100% 🎉', 'Completed 100% 🎉')
                                          : store.tr(
                                              'متبقي ${remHrs.toStringAsFixed(1)} ساعة',
                                              '${remHrs.toStringAsFixed(1)}h remaining',
                                            ),
                                      style: TextStyle(fontSize: 11, color: remHrs <= 0 ? p.tealAccent : p.textMuted),
                                    );
                                  }(),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 6,
                                    runSpacing: 6,
                                    alignment: WrapAlignment.end,
                                    children: [
                                      () {
                                        final running = _timerSubjectId == sub.id;
                                        final mm = (_timerSeconds ~/ 60).toString().padLeft(2, '0');
                                        final ss = (_timerSeconds % 60).toString().padLeft(2, '0');
                                        return ActionChip(
                                          visualDensity: VisualDensity.compact,
                                          backgroundColor: running ? p.tealAccent.withValues(alpha: 0.22) : null,
                                          avatar: Icon(
                                            running ? Icons.stop_rounded : Icons.play_arrow_rounded,
                                            size: 15,
                                            color: running ? p.tealAccent : p.primaryAccent,
                                          ),
                                          label: Text(
                                            running ? '$mm:$ss' : store.tr('ابدأ', 'Start'),
                                            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                                          ),
                                          onPressed: () => _toggleTrackTimer(sub),
                                        );
                                      }(),
                                      for (final m in const [15, 30, 60])
                                        ActionChip(
                                          visualDensity: VisualDensity.compact,
                                          label: Text('+${m}m', style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                                          onPressed: () => store.addStudySession(
                                            subjectId: sub.id,
                                            topic: store.tr('جلسة دراسة سريعة', 'Quick study session'),
                                            minutes: m,
                                          ),
                                        ),
                                      ActionChip(
                                        visualDensity: VisualDensity.compact,
                                        avatar: const Icon(Icons.tune_rounded, size: 14),
                                        label: Text(store.tr('مخصص', 'Custom'), style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                                        onPressed: () => _showCustomSessionDialog(sub),
                                      ),
                                      ActionChip(
                                        visualDensity: VisualDensity.compact,
                                        avatar: const Icon(Icons.history_rounded, size: 14),
                                        label: Text(store.tr('السجل', 'History'), style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
                                        onPressed: () => _showSessionHistory(sub),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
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
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).size.width >= 900 ? 0 : 84),
        child: FloatingActionButton.extended(
          onPressed: _showAddNote,
          icon: const Icon(Icons.note_add_rounded),
          label: Text(store.tr('ملاحظة', 'Note')),
        ),
      ),
      body: Column(
        children: [
          CurvedTabHeader(
            title: store.tr('المعرفة', 'Notes'),
            subtitle: store.tr('الملاحظات، المراجع والأفكار المثبتة', 'Vault, references & pinned ideas'),
            onOpenMenu: widget.onOpenMenu,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 115),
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
          ),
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

  Future<void> _shareShoppingList(BuildContext context) async {
    final pending = store.shoppingItems.where((i) => !i.checked).toList();
    final buf = StringBuffer()..writeln(store.tr('🛒 قائمة المشتريات — Do7a Hub', '🛒 Shopping List — Do7a Hub'));
    if (pending.isEmpty) {
      buf.writeln(store.tr('• لا توجد أغراض متبقية حالياً.', '• Nothing left to buy.'));
    } else {
      for (final item in pending) {
        buf.writeln('☐ ${item.name}${item.quantity.isNotEmpty ? ' (${item.quantity})' : ''}');
      }
    }
    await Clipboard.setData(ClipboardData(text: buf.toString()));
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(store.tr('تم نسخ قائمة المشتريات للمشاركة', 'Shopping list copied'))),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final today = DateUtil.todayISO();

    return Scaffold(
      body: Column(
        children: [
          CurvedTabHeader(
            title: store.tr('شؤون البيت', 'Household'),
            subtitle: store.tr('النباتات، المشتريات والصيانة الدورية', 'Plants, shopping & maintenance'),
            onOpenMenu: onOpenMenu,
            actions: [
              IconButton(
                tooltip: store.tr('مشاركة قائمة المشتريات', 'Share Shopping List'),
                onPressed: () => _shareShoppingList(context),
                style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.12)),
                icon: const Icon(Icons.share_rounded),
              ),
            ],
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 150),
              children: [
          SectionHeader(
            title: store.tr('النباتات والري', 'Plants & Watering'),
            trailing: IconButton(
              icon: const Icon(Icons.add_circle_outline_rounded),
              onPressed: () async {
                final nameCtrl = TextEditingController();
                final daysCtrl = TextEditingController(text: '3');
                await showDialog<void>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(store.tr('إضافة نبات', 'Add Plant')),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(controller: nameCtrl, autofocus: true, decoration: InputDecoration(labelText: store.tr('الاسم', 'Name'))),
                        const SizedBox(height: 8),
                        TextField(controller: daysCtrl, keyboardType: TextInputType.number, decoration: InputDecoration(labelText: store.tr('كل كم يوم', 'Every N days'))),
                      ],
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: Text(store.tr('إلغاء', 'Cancel'))),
                      FilledButton(
                        onPressed: () {
                          if (nameCtrl.text.trim().isNotEmpty) {
                            store.addPlant(name: nameCtrl.text, wateringIntervalDays: int.tryParse(daysCtrl.text) ?? 3);
                          }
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
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: store.tr('نسخ للمشاركة', 'Copy to share'),
                  icon: const Icon(Icons.copy_rounded, size: 18),
                  onPressed: () => _shareShoppingList(context),
                ),
                IconButton(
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
              ],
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
          SectionHeader(
            title: store.tr('الصيانة الدورية', 'Maintenance'),
            trailing: IconButton(
              icon: const Icon(Icons.add_circle_outline_rounded),
              onPressed: () async {
                final titleCtrl = TextEditingController();
                final appCtrl = TextEditingController();
                await showDialog<void>(
                  context: context,
                  builder: (ctx) => AlertDialog(
                    title: Text(store.tr('موعد صيانة جديد', 'New Maintenance')),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextField(controller: titleCtrl, autofocus: true, decoration: InputDecoration(labelText: store.tr('المهمة', 'Task'))),
                        const SizedBox(height: 8),
                        TextField(controller: appCtrl, decoration: InputDecoration(labelText: store.tr('الجهاز', 'Appliance'))),
                      ],
                    ),
                    actions: [
                      TextButton(onPressed: () => Navigator.pop(ctx), child: Text(store.tr('إلغاء', 'Cancel'))),
                      FilledButton(
                        onPressed: () {
                          if (titleCtrl.text.trim().isNotEmpty) {
                            store.addMaintenance(
                              title: titleCtrl.text,
                              appliance: appCtrl.text,
                              dueDate: DateUtil.addDaysISO(today, 7),
                            );
                          }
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
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 8. Calendar (Interactive Monthly Grid + Agenda)
// ---------------------------------------------------------------------------
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, required this.store, required this.onOpenMenu});
  final HubStore store;
  final VoidCallback onOpenMenu;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  late DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  String? _selectedDayIso;

  String _isoFor(int year, int month, int day) =>
      '$year-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    final store = widget.store;
    final todayIso = DateUtil.todayISO();

    final items = <({String date, String title, String tag, Color color})>[];
    for (final e in store.events) {
      items.add((date: e.date, title: e.time.isNotEmpty ? '${e.time} • ${e.title}' : e.title, tag: store.tr('موعد', 'Event'), color: p.primaryAccent));
    }
    for (final t in store.tasks.where((t) => !t.completed && t.dueDate.isNotEmpty)) {
      items.add((date: t.dueDate, title: t.title, tag: store.tr('مهمة', 'Task'), color: p.tealAccent));
    }
    for (final b in store.bills.where((b) => !b.paid)) {
      items.add((date: b.dueDate, title: b.title, tag: store.tr('فاتورة', 'Bill'), color: p.warning));
    }
    items.sort((a, b) => a.date.compareTo(b.date));

    final filtered = _selectedDayIso == null
        ? items
        : items.where((it) => it.date == _selectedDayIso).toList();

    final daysInMonth = DateTime(_month.year, _month.month + 1, 0).day;
    final firstWeekdayOffset = DateTime(_month.year, _month.month, 1).weekday % 7; // Sun=0

    final dotMap = <String, Set<Color>>{};
    for (final it in items) {
      dotMap.putIfAbsent(it.date, () => <Color>{}).add(it.color);
    }

    return Scaffold(
      floatingActionButton: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).size.width >= 900 ? 0 : 84),
        child: FloatingActionButton.extended(
          onPressed: () async {
            final titleCtrl = TextEditingController();
            final timeCtrl = TextEditingController(text: '18:00');
            final targetDate = _selectedDayIso ?? todayIso;
            await showDialog<void>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text('${store.tr('موعد جديد', 'New Event')} • $targetDate'),
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(controller: titleCtrl, autofocus: true, decoration: InputDecoration(labelText: store.tr('العنوان', 'Title'))),
                    const SizedBox(height: 8),
                    TextField(controller: timeCtrl, decoration: InputDecoration(labelText: store.tr('الوقت (HH:MM)', 'Time (HH:MM)'))),
                  ],
                ),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx), child: Text(store.tr('إلغاء', 'Cancel'))),
                  FilledButton(
                    onPressed: () {
                      if (titleCtrl.text.trim().isNotEmpty) {
                        store.addEvent(title: titleCtrl.text, date: targetDate, time: timeCtrl.text);
                      }
                      Navigator.pop(ctx);
                    },
                    child: Text(store.tr('حفظ', 'Save')),
                  ),
                ],
              ),
            );
          },
          icon: const Icon(Icons.add_rounded),
          label: Text(store.tr('موعد', 'Event')),
        ),
      ),
      body: Column(
        children: [
          CurvedTabHeader(
            title: store.tr('التقويم', 'Calendar'),
            subtitle: store.tr('عرض شهري، المواعيد والفواتير', 'Monthly grid, events & bills'),
            onOpenMenu: widget.onOpenMenu,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 172),
              children: [
                // Interactive Monthly Calendar Grid
                Card(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 10, 12, 14),
                    child: Column(
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.chevron_left_rounded),
                              onPressed: () => setState(() {
                                _month = DateTime(_month.year, _month.month - 1);
                              }),
                            ),
                            Text(
                              '${_month.year} / ${_month.month.toString().padLeft(2, '0')}',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: p.textPrimary),
                            ),
                            IconButton(
                              icon: const Icon(Icons.chevron_right_rounded),
                              onPressed: () => setState(() {
                                _month = DateTime(_month.year, _month.month + 1);
                              }),
                            ),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: (store.isAr
                                  ? const ['ح', 'ن', 'ث', 'ر', 'خ', 'ج', 'س']
                                  : const ['S', 'M', 'T', 'W', 'T', 'F', 'S'])
                              .map((d) => Expanded(
                                    child: Center(
                                      child: Text(d, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.textMuted)),
                                    ),
                                  ))
                              .toList(),
                        ),
                        const SizedBox(height: 6),
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 7,
                            mainAxisSpacing: 4,
                            crossAxisSpacing: 4,
                          ),
                          itemCount: firstWeekdayOffset + daysInMonth,
                          itemBuilder: (ctx, i) {
                            if (i < firstWeekdayOffset) return const SizedBox.shrink();
                            final day = i - firstWeekdayOffset + 1;
                            final iso = _isoFor(_month.year, _month.month, day);
                            final isToday = iso == todayIso;
                            final isSelected = iso == _selectedDayIso;
                            final dots = dotMap[iso] ?? const <Color>{};
                            return InkWell(
                              borderRadius: BorderRadius.circular(12),
                              onTap: () => setState(() => _selectedDayIso = isSelected ? null : iso),
                              child: Container(
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? p.tealAccent
                                      : isToday
                                          ? p.tealAccent.withValues(alpha: 0.16)
                                          : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      '$day',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: (isToday || isSelected) ? FontWeight.w800 : FontWeight.w500,
                                        color: isSelected
                                            ? const Color(0xFF04261F)
                                            : isToday
                                                ? p.tealAccent
                                                : p.textPrimary,
                                      ),
                                    ),
                                    if (dots.isNotEmpty)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 2),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: dots.take(3).map((c) => Container(
                                                width: 4,
                                                height: 4,
                                                margin: const EdgeInsets.symmetric(horizontal: 1),
                                                decoration: BoxDecoration(
                                                  color: isSelected ? const Color(0xFF04261F) : c,
                                                  shape: BoxShape.circle,
                                                ),
                                              )).toList(),
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        _selectedDayIso == null
                            ? store.tr('كل المواعيد القادمة', 'All Upcoming')
                            : '${store.tr('مواعيد يوم', 'Items on')} $_selectedDayIso',
                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: p.textPrimary),
                      ),
                    ),
                    if (_selectedDayIso != null)
                      TextButton(
                        onPressed: () => setState(() => _selectedDayIso = null),
                        child: Text(store.tr('عرض الكل', 'Show all')),
                      ),
                  ],
                ),
                const SizedBox(height: 6),
                if (filtered.isEmpty)
                  EmptyStateCard(
                    icon: Icons.calendar_month_rounded,
                    title: store.tr('لا توجد عناصر في هذا اليوم', 'Nothing scheduled'),
                    subtitle: store.tr('اضغط زر موعد لإضافة حدث جديد.', 'Tap Event below to add something.'),
                  )
                else
                  ...filtered.map((it) => Padding(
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
                      )),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// 9. Settings (Themes, PIN Lock, Reminders, External App Bridge, Drive Sync, Backup)
// ---------------------------------------------------------------------------
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.store, required this.onOpenMenu});
  final HubStore store;
  final VoidCallback onOpenMenu;

  Future<void> _showPinDialog(BuildContext context) async {
    final ctrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(store.hasPin ? store.tr('تغيير رمز PIN', 'Change PIN') : store.tr('تفعيل قفل PIN', 'Enable PIN Lock')),
        content: TextField(
          controller: ctrl,
          maxLength: 4,
          obscureText: true,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(labelText: store.tr('4 أرقام', '4 digits')),
        ),
        actions: [
          if (store.hasPin)
            TextButton(
              onPressed: () {
                store.clearPin();
                Navigator.pop(ctx);
              },
              child: Text(store.tr('إزالة القفل', 'Remove PIN'), style: TextStyle(color: context.palette.danger)),
            ),
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(store.tr('إلغاء', 'Cancel'))),
          FilledButton(
            onPressed: () {
              if (ctrl.text.trim().length == 4) {
                store.setPin(ctrl.text.trim());
              }
              Navigator.pop(ctx);
            },
            child: Text(store.tr('حفظ', 'Save')),
          ),
        ],
      ),
    );
  }

  Future<void> _showPasteImportDialog(BuildContext context, {required bool isHabit360}) async {
    final ctrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          isHabit360
              ? store.tr('استيراد من Habit360-Personal (JSON)', 'Import Habit360-Personal (JSON)')
              : store.tr('استيراد من Do7a Finance (JSON / CSV)', 'Import Do7a Finance (JSON / CSV)'),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: TextField(
            controller: ctrl,
            maxLines: 6,
            decoration: InputDecoration(
              hintText: isHabit360
                  ? '{"habits": [...], "logs": {...}, "todos": [...]}'
                  : 'date,type,amount,category,title\n2026-12-25,expense,120.50,Food,Lunch',
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              final data = await Clipboard.getData(Clipboard.kTextPlain);
              if (data?.text != null) ctrl.text = data!.text!;
            },
            child: Text(store.tr('لصق من الحافظة', 'Paste')),
          ),
          FilledButton(
            onPressed: () async {
              final res = isHabit360
                  ? await store.importHabit360Json(ctrl.text)
                  : await store.importFinanceData(ctrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                final msg = res.ok
                    ? (isHabit360
                        ? store.tr(
                            'تم استيراد ${res.habitsAdded} عادة، ${res.habitLogsAdded} سجل، ${res.tasksAdded} مهمة',
                            'Imported ${res.habitsAdded} habits, ${res.habitLogsAdded} logs, ${res.tasksAdded} tasks',
                          )
                        : store.tr(
                            'تم استيراد ${res.transactionsAdded} حركة مالية بنجاح',
                            'Imported ${res.transactionsAdded} transactions',
                          ))
                    : (res.error ?? 'Import failed');
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
              }
            },
            child: Text(store.tr('استيراد', 'Import')),
          ),
        ],
      ),
    );
  }

  Future<void> _showSummaryImportDialog(BuildContext context, String fileName) async {
    final ctrl = TextEditingController();
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('${store.tr('تحديث', 'Import')} $fileName'),
        content: SizedBox(
          width: double.maxFinite,
          child: TextField(
            controller: ctrl,
            maxLines: 6,
            decoration: const InputDecoration(hintText: '{"schemaVersion": 1, "app": "...", ...}'),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              final data = await Clipboard.getData(Clipboard.kTextPlain);
              if (data?.text != null) ctrl.text = data!.text!;
            },
            child: Text(store.tr('لصق', 'Paste')),
          ),
          FilledButton(
            onPressed: () async {
              final res = await store.applyExternalSummaryJson(ctrl.text);
              if (ctx.mounted) Navigator.pop(ctx);
              if (context.mounted) {
                final msg = switch (res.status) {
                  'updated' => store.tr('تم تحديث الملخص بنجاح (${res.app})', 'Summary updated (${res.app})'),
                  'unchanged' => store.tr('البيانات لم تتغير (نفس الـ Hash — 0 KB)', 'Unchanged (same hash — skipped)'),
                  _ => res.message ?? 'Invalid JSON',
                };
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
              }
            },
            child: Text(store.tr('تطبيق', 'Apply')),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.palette;

    return Scaffold(
      body: Column(
        children: [
          CurvedTabHeader(
            title: store.tr('الإعدادات', 'Settings'),
            subtitle: store.tr('المظهر، المزامنة، التخصيص والأمان', 'Theme, sync, layout & security'),
            onOpenMenu: onOpenMenu,
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 150),
              children: [
                // 0. Quick Status Overview Card
                () {
                  final connectedCount = [
                    store.myFinanceSummary,
                    store.habits360Summary,
                    store.cardMemoSummary,
                    store.do7aKnowledgeSummary,
                  ].where((e) => e != null).length;
                  final totalRecords = store.tasks.length +
                      store.goals.length +
                      store.subjects.length +
                      store.notes.length +
                      store.events.length;
                  final lastSyncLabel = store.lastSyncAt != null && store.lastSyncAt!.length >= 16
                      ? store.lastSyncAt!.substring(5, 16).replaceAll('T', ' ')
                      : '—';
                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          p.tealAccent.withValues(alpha: 0.16),
                          p.cardBg,
                          p.primaryAccent.withValues(alpha: 0.12),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(color: p.tealAccent.withValues(alpha: 0.30)),
                    ),
                    child: Row(
                      children: [
                        _MiniStat(label: store.tr('متصل', 'Linked'), value: '$connectedCount/4', color: p.tealAccent),
                        _MiniStat(label: store.tr('سجلات', 'Records'), value: '$totalRecords', color: p.primaryAccent),
                        _MiniStat(label: store.tr('آخر مزامنة', 'Last Sync'), value: lastSyncLabel, color: p.warning),
                      ],
                    ),
                  );
                }(),
                // 1. Appearance & Quick Preferences (clean & always accessible)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          store.tr('المظهر والثيمات', 'Appearance'),
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: p.textSecondary),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: AppThemeMode.values.map((m) {
                            final pal = AppPalette.of(m);
                            return ChoiceChip(
                              selected: store.themeMode == m,
                              onSelected: (_) => store.setTheme(m),
                              avatar: CircleAvatar(backgroundColor: pal.tealAccent, radius: 6),
                              label: Text(m.label(store.isAr), style: const TextStyle(fontSize: 12)),
                            );
                          }).toList(),
                        ),
                        const Divider(height: 22),
                        Row(
                          children: [
                            Expanded(
                              child: SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                dense: true,
                                title: Text(store.tr('العربية (RTL)', 'Arabic (RTL)'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                                value: store.isAr,
                                onChanged: (_) => store.toggleLanguage(),
                              ),
                            ),
                            const SizedBox(width: 8),
                            DropdownButton<String>(
                              value: store.currency,
                              underline: const SizedBox.shrink(),
                              items: ['EGP', 'USD', 'EUR', 'SAR']
                                  .map((c) => DropdownMenuItem(value: c, child: Text(c, style: const TextStyle(fontSize: 13))))
                                  .toList(),
                              onChanged: (v) {
                                if (v != null) store.setCurrency(v);
                              },
                            ),
                          ],
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          title: Text(store.tr('إخفاء المبالغ (الخصوصية)', 'Privacy Mode (Hide Amounts)'), style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                          value: store.privacyMode,
                          onChanged: (_) => store.togglePrivacy(),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),

                // 2. Connected Apps Sync (compact & clean)
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: Icon(
                          store.safFolderLinked ? Icons.folder_copy_rounded : Icons.folder_shared_outlined,
                          color: p.tealAccent,
                        ),
                        title: Text(store.tr('مجلد المزامنة', 'Sync Folder'), style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                          '${store.syncFolderName}/  •  ${store.safFolderLinked ? store.tr('مرتبط محلياً', 'Linked') : store.tr('غير مرتبط', 'Not linked')}',
                          style: TextStyle(fontSize: 11.5, color: p.textSecondary),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                        child: Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            FilledButton.tonalIcon(
                              icon: const Icon(Icons.folder_open_rounded, size: 16),
                              label: Text(store.tr('اختيار المجلد', 'Pick Folder')),
                              onPressed: () async {
                                final res = await store.pickSafFolderAndSync();
                                if (!res.picked || !context.mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(store.tr(
                                      'تم الربط • ملفات: ${res.found} • محدث: ${res.updated}',
                                      'Linked • files: ${res.found} • updated: ${res.updated}',
                                    )),
                                  ),
                                );
                              },
                            ),
                            FilledButton.icon(
                              icon: const Icon(Icons.sync_rounded, size: 16),
                              label: Text(store.tr('مزامنة', 'Sync')),
                              onPressed: () async {
                                final res = await store.syncFromSafFolder();
                                if (!context.mounted) return;
                                final msg = !store.safFolderLinked
                                    ? store.tr('اختر مجلد Do7aHubSync أولاً', 'Pick Do7aHubSync folder first')
                                    : store.tr(
                                        'محدث: ${res.updated} • بدون تغيير: ${res.unchanged}',
                                        'Updated: ${res.updated} • unchanged: ${res.unchanged}',
                                      );
                                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
                              },
                            ),
                            TextButton(
                              onPressed: store.loadSampleExternalSummaries,
                              child: Text(store.tr('معاينة', 'Preview')),
                            ),
                          ],
                        ),
                      ),
                      ExpansionTile(
                        shape: const Border(),
                        collapsedShape: const Border(),
                        tilePadding: const EdgeInsets.symmetric(horizontal: 14),
                        title: Text(store.tr('تفاصيل الملفات (4)', 'Summary Files (4)'), style: TextStyle(fontSize: 13, color: p.textSecondary, fontWeight: FontWeight.w600)),
                        children: [
                          ListTile(
                            dense: true,
                            leading: Icon(Icons.account_balance_wallet_rounded, size: 18, color: p.tealAccent),
                            title: const Text('my_finance_summary.json', style: TextStyle(fontSize: 12.5)),
                            subtitle: Text(
                              store.myFinanceSummary != null ? 'Hash: ${store.myFinanceSummary!.hash.substring(0, 8)}' : '—',
                              style: TextStyle(fontSize: 11, color: p.textMuted),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.input_rounded, size: 18),
                              onPressed: () => _showSummaryImportDialog(context, 'my_finance_summary.json'),
                            ),
                          ),
                          ListTile(
                            dense: true,
                            leading: Icon(Icons.track_changes_rounded, size: 18, color: p.primaryAccent),
                            title: const Text('habits360_summary.json', style: TextStyle(fontSize: 12.5)),
                            subtitle: Text(
                              store.habits360Summary != null ? 'Hash: ${store.habits360Summary!.hash.substring(0, 8)}' : '—',
                              style: TextStyle(fontSize: 11, color: p.textMuted),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.input_rounded, size: 18),
                              onPressed: () => _showSummaryImportDialog(context, 'habits360_summary.json'),
                            ),
                          ),
                          ListTile(
                            dense: true,
                            leading: Icon(Icons.style_rounded, size: 18, color: p.warning),
                            title: const Text('cardmemo_summary.json', style: TextStyle(fontSize: 12.5)),
                            subtitle: Text(
                              store.cardMemoSummary != null ? 'Hash: ${store.cardMemoSummary!.hash.substring(0, 8)}' : '—',
                              style: TextStyle(fontSize: 11, color: p.textMuted),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.input_rounded, size: 18),
                              onPressed: () => _showSummaryImportDialog(context, 'cardmemo_summary.json'),
                            ),
                          ),
                          ListTile(
                            dense: true,
                            leading: Icon(Icons.auto_stories_rounded, size: 18, color: p.tealAccent),
                            title: const Text('do7a_knowledge_summary.json', style: TextStyle(fontSize: 12.5)),
                            subtitle: Text(
                              store.do7aKnowledgeSummary != null ? 'Hash: ${store.do7aKnowledgeSummary!.hash.substring(0, 8)}' : '—',
                              style: TextStyle(fontSize: 11, color: p.textMuted),
                            ),
                            trailing: IconButton(
                              icon: const Icon(Icons.input_rounded, size: 18),
                              onPressed: () => _showSummaryImportDialog(context, 'do7a_knowledge_summary.json'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 3. Collapsible Home Customization
                Card(
                  child: ExpansionTile(
                    shape: const Border(),
                    collapsedShape: const Border(),
                    leading: Icon(Icons.dashboard_customize_outlined, color: p.primaryAccent),
                    title: Text(store.tr('تخصيص شاشة الهوم', 'Customize Home'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    children: [
                      SwitchListTile(
                        dense: true,
                        title: Text(store.tr('المربعات السريعة (2x2)', 'Quick Metrics (2x2)')),
                        value: store.showHomeMetrics,
                        onChanged: (v) => store.setHomeWidgetVisibility(metrics: v),
                      ),
                      SwitchListTile(
                        dense: true,
                        title: Text(store.tr('مؤشر الحياة (Life Pulse)', 'Life Pulse Score')),
                        value: store.showHomeLifePulse,
                        onChanged: (v) => store.setHomeWidgetVisibility(lifePulse: v),
                      ),
                      SwitchListTile(
                        dense: true,
                        title: Text(store.tr('موجز الصباح والمساء', 'Morning / Evening Brief')),
                        value: store.showHomeDailyBrief,
                        onChanged: (v) => store.setHomeWidgetVisibility(dailyBrief: v),
                      ),
                      SwitchListTile(
                        dense: true,
                        title: Text(store.tr('الرؤى الذكية المحلية', 'Smart Insights')),
                        value: store.showHomeSmartInsights,
                        onChanged: (v) => store.setHomeWidgetVisibility(smartInsights: v),
                      ),
                      SwitchListTile(
                        dense: true,
                        title: Text(store.tr('رسم نشاط آخر 7 أيام', 'Last 7 Days Activity')),
                        value: store.showHomeWeeklyChart,
                        onChanged: (v) => store.setHomeWidgetVisibility(weeklyChart: v),
                      ),
                      SwitchListTile(
                        dense: true,
                        title: Text(store.tr('مهام اليوم', "Today's Tasks")),
                        value: store.showHomeTodayTasks,
                        onChanged: (v) => store.setHomeWidgetVisibility(todayTasks: v),
                      ),
                      SwitchListTile(
                        dense: true,
                        title: Text(store.tr('الملاحظات المثبتة', 'Pinned Notes')),
                        value: store.showHomePinnedNotes,
                        onChanged: (v) => store.setHomeWidgetVisibility(pinnedNotes: v),
                      ),
                      SwitchListTile(
                        dense: true,
                        title: Text(store.tr('شريط التطبيقات المرتبطة', 'Connected Apps Strip')),
                        value: store.showHomeConnectedApps,
                        onChanged: (v) => store.setHomeWidgetVisibility(connectedApps: v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 4. Collapsible Security & Reminders
                Card(
                  child: ExpansionTile(
                    shape: const Border(),
                    collapsedShape: const Border(),
                    leading: Icon(store.hasPin ? Icons.lock_rounded : Icons.security_rounded, color: p.tealAccent),
                    title: Text(store.tr('الأمان والتذكيرات', 'Security & Reminders'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    children: [
                      ListTile(
                        dense: true,
                        leading: Icon(store.hasPin ? Icons.lock_rounded : Icons.lock_open_rounded, size: 19, color: p.tealAccent),
                        title: Text(store.tr('قفل التطبيق برمز PIN', 'App PIN Lock')),
                        subtitle: Text(store.hasPin ? store.tr('مفعّل', 'Enabled') : store.tr('غير مفعّل', 'Disabled'), style: const TextStyle(fontSize: 11)),
                        onTap: () => _showPinDialog(context),
                      ),
                      SwitchListTile(
                        dense: true,
                        secondary: Icon(Icons.notifications_active_outlined, size: 19, color: p.warning),
                        title: Text(store.tr('تذكير يومي', 'Daily Reminder')),
                        subtitle: Text('${store.reminderHour.toString().padLeft(2, '0')}:${store.reminderMinute.toString().padLeft(2, '0')}', style: const TextStyle(fontSize: 11)),
                        value: store.remindersEnabled,
                        onChanged: (v) => store.setReminders(enabled: v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),

                // 5. Collapsible Backup, Import & Data
                Card(
                  child: ExpansionTile(
                    shape: const Border(),
                    collapsedShape: const Border(),
                    leading: Icon(Icons.backup_outlined, color: p.warning),
                    title: Text(store.tr('النسخ الاحتياطي والبيانات', 'Backup & Data'), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                    children: [
                      ListTile(
                        dense: true,
                        leading: Icon(Icons.save_outlined, size: 19, color: p.tealAccent),
                        title: Text(store.tr('حفظ نسخة احتياطية في Do7aHubSync', 'Save Backup to Do7aHubSync')),
                        onTap: () async {
                          final ok = await store.backupToSafFolder();
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(ok
                                    ? store.tr('تم حفظ النسخة الاحتياطية في Do7aHubSync', 'Backup saved to Do7aHubSync')
                                    : store.tr('اربط مجلد Do7aHubSync أولاً', 'Link Do7aHubSync folder first')),
                              ),
                            );
                          }
                        },
                      ),
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.copy_rounded, size: 19),
                        title: Text(store.tr('نسخ نسخة احتياطية JSON', 'Copy JSON Backup')),
                        onTap: () async {
                          final jsonStr = await store.exportBackupString();
                          await Clipboard.setData(ClipboardData(text: jsonStr));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(store.tr('تم نسخ النسخة الاحتياطية', 'Backup JSON copied'))),
                            );
                          }
                        },
                      ),
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.restore_rounded, size: 19),
                        title: Text(store.tr('استعادة JSON من الحافظة', 'Restore JSON from Clipboard')),
                        onTap: () async {
                          final data = await Clipboard.getData(Clipboard.kTextPlain);
                          final ok = data?.text != null && await store.importBackupString(data!.text!);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(ok ? store.tr('تمت الاستعادة بنجاح', 'Restored') : store.tr('بيانات غير صالحة', 'Invalid JSON'))),
                            );
                          }
                        },
                      ),
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.table_view_rounded, size: 19),
                        title: Text(store.tr('تصدير المالية CSV', 'Export Finance CSV')),
                        onTap: () async {
                          await Clipboard.setData(ClipboardData(text: store.exportFinanceCsv()));
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(content: Text(store.tr('تم نسخ CSV للحافظة', 'CSV copied'))),
                            );
                          }
                        },
                      ),
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.import_export_rounded, size: 19),
                        title: Text(store.tr('استيراد Habit360-Personal JSON', 'Import Habit360 JSON')),
                        onTap: () => _showPasteImportDialog(context, isHabit360: true),
                      ),
                      ListTile(
                        dense: true,
                        leading: const Icon(Icons.import_export_rounded, size: 19),
                        title: Text(store.tr('استيراد Do7a Finance JSON/CSV', 'Import Finance JSON/CSV')),
                        onTap: () => _showPasteImportDialog(context, isHabit360: false),
                      ),
                      ListTile(
                        dense: true,
                        leading: Icon(Icons.auto_awesome_rounded, size: 19, color: p.primaryAccent),
                        title: Text(store.tr('تحميل بيانات تجريبية', 'Load Sample Data')),
                        onTap: store.loadSampleData,
                      ),
                      ListTile(
                        dense: true,
                        leading: Icon(Icons.delete_forever_rounded, size: 19, color: p.danger),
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
                    'Do7a Hub v1.15.0+16',
                    style: TextStyle(fontSize: 12, color: p.textMuted),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({required this.label, required this.value, required this.color});
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    return Expanded(
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w900,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 11, color: p.textSecondary)),
        ],
      ),
    );
  }
}
