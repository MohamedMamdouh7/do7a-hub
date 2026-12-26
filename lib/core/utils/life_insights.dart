import '../data/hub_store.dart';
import '../models/models.dart';
import 'finance_engine.dart';
import 'money.dart';
import 'progress_stats.dart';

class LifePulseResult {
  const LifePulseResult({
    required this.score,
    required this.label,
    required this.reason,
    required this.habitsScore,
    required this.tasksScore,
    required this.learningScore,
    required this.financeScore,
  });

  final int score;
  final String label;
  final String reason;
  final int habitsScore;
  final int tasksScore;
  final int learningScore;
  final int financeScore;
}

class SmartInsight {
  const SmartInsight({
    required this.title,
    required this.body,
    required this.kind,
  });

  final String title;
  final String body;
  /// 'positive' | 'warning' | 'info'
  final String kind;
}

class DailyBrief {
  const DailyBrief({
    required this.isMorning,
    required this.title,
    required this.subtitle,
    required this.topTasks,
    required this.dueLearningCount,
    required this.upcomingBillsCount,
    required this.doneTasksToday,
    required this.studyMinutesToday,
    required this.eveningPrompt,
  });

  final bool isMorning;
  final String title;
  final String subtitle;
  final List<TaskRecord> topTasks;
  final int dueLearningCount;
  final int upcomingBillsCount;
  final int doneTasksToday;
  final int studyMinutesToday;
  final String eveningPrompt;
}

class LifePulseEngine {
  const LifePulseEngine._();

  static LifePulseResult compute(HubStore store, {DateTime? now}) {
    final isAr = store.isAr;
    final today = DateUtil.todayISO();
    final month = DateUtil.currentMonthISO();

    final localStats = ProgressStats.compute(
      tasks: store.tasks,
      habitLogs: store.habitLogs,
      sessions: store.studySessions,
      workouts: store.workouts,
      totalHabits: store.habits.length,
      isAr: isAr,
    );

    // 1. Habits (0-100)
    final habitsScore = (store.habits360Summary?.completionPct ?? localStats.todayScorePct).clamp(0, 100);

    // 2. Tasks (0-100)
    final relevantTasks = store.tasks.where((t) => t.dueDate.isEmpty || t.dueDate.compareTo(today) <= 0).toList();
    final doneTasks = relevantTasks.where((t) => t.completed).length;
    final tasksScore = relevantTasks.isEmpty
        ? (store.tasks.any((t) => t.completed) ? 85 : 50)
        : ((doneTasks / relevantTasks.length) * 100).round().clamp(0, 100);

    // 3. Learning (0-100) combining CardMemo, Do7a Knowledge & local study sessions
    final localStudyMinsToday = store.studySessions
        .where((s) => s.date == today)
        .fold<int>(0, (sum, s) => sum + s.durationMinutes);
    final cmMins = store.cardMemoSummary?.reviewMinutesToday ?? 0;
    final knMins = store.do7aKnowledgeSummary?.studyMinutesToday ?? 0;
    final totalStudyMins = localStudyMinsToday + cmMins + knMins;
    final cmBonus = (store.cardMemoSummary?.wordsToday ?? 0) * 2;
    final knBonus = (store.do7aKnowledgeSummary?.notesToday ?? 0) * 15;
    final learningScore = ((totalStudyMins * 1.6) + cmBonus + knBonus).round().clamp(0, 100);

    // 4. Finance (0-100)
    final localFin = FinanceEngine.computeMonthSummary(
      month,
      store.transactions,
      store.recurringRules,
      store.recurringOverrides,
    );
    final extFin = store.myFinanceSummary;
    final int financeScore;
    if (extFin != null) {
      final savings = extFin.savingsRatePct.clamp(0, 100);
      final netBonus = extFin.netBalanceMinor >= 0 ? 35 : 0;
      financeScore = (netBonus + (savings * 0.65)).round().clamp(0, 100);
    } else if (store.transactions.isNotEmpty) {
      final netBonus = localFin.netBalanceMinor >= 0 ? 55 : 20;
      final billPenalty = store.bills.where((b) => !b.paid && b.dueDate.compareTo(today) < 0).length * 10;
      financeScore = (netBonus + 30 - billPenalty).clamp(0, 100);
    } else {
      financeScore = 55;
    }

    final weighted = (habitsScore * 0.30 + tasksScore * 0.25 + learningScore * 0.25 + financeScore * 0.20)
        .round()
        .clamp(0, 100);

    final label = isAr
        ? (weighted >= 80
            ? 'يوم استثنائي'
            : weighted >= 60
                ? 'إيقاع جيد'
                : weighted >= 40
                    ? 'متوسط — قابل للتحسين'
                    : 'بداية هادئة')
        : (weighted >= 80
            ? 'Peak Flow'
            : weighted >= 60
                ? 'Solid Rhythm'
                : weighted >= 40
                    ? 'Steady'
                    : 'Warming Up');

    // Pick the strongest & weakest component for a crisp 1-line explanation
    final entries = [
      (key: isAr ? 'العادات' : 'Habits', val: habitsScore),
      (key: isAr ? 'المهام' : 'Tasks', val: tasksScore),
      (key: isAr ? 'التعلم' : 'Learning', val: learningScore),
      (key: isAr ? 'المالية' : 'Finance', val: financeScore),
    ]..sort((a, b) => b.val.compareTo(a.val));

    final best = entries.first;
    final weak = entries.last;
    final reason = isAr
        ? (weighted >= 75
            ? 'الأقوى اليوم: ${best.key} (${best.val}%)'
            : 'الأقوى: ${best.key} (${best.val}%) • ادفع ${weak.key} (${weak.val}%)')
        : (weighted >= 75
            ? 'Strongest today: ${best.key} (${best.val}%)'
            : 'Top: ${best.key} (${best.val}%) • Boost ${weak.key} (${weak.val}%)');

    return LifePulseResult(
      score: weighted,
      label: label,
      reason: reason,
      habitsScore: habitsScore,
      tasksScore: tasksScore,
      learningScore: learningScore,
      financeScore: financeScore,
    );
  }
}

class SmartInsightsEngine {
  const SmartInsightsEngine._();

  static List<SmartInsight> generate(HubStore store) {
    final isAr = store.isAr;
    final insights = <SmartInsight>[];
    final today = DateUtil.todayISO();

    // 1. Cross-app correlation from daily snapshots (Habits vs Finance net)
    final both = store.snapshots
        .where((s) => s.habitsCompletionPct != null && s.financeNetMinor != null)
        .toList();
    if (both.length >= 2) {
      final highDays = both.where((s) => s.habitsCompletionPct! >= 70).toList();
      final lowDays = both.where((s) => s.habitsCompletionPct! < 70).toList();
      if (highDays.isNotEmpty && lowDays.isNotEmpty) {
        final avgHigh = highDays.fold<int>(0, (sum, s) => sum + s.financeNetMinor!) / highDays.length;
        final avgLow = lowDays.fold<int>(0, (sum, s) => sum + s.financeNetMinor!) / lowDays.length;
        if (avgHigh > avgLow) {
          insights.add(SmartInsight(
            title: isAr ? 'ارتباط العادات بالمال' : 'Habits ↔ Money Pattern',
            body: isAr
                ? 'في أيام الالتزام (+70% عادات)، صافي رصيدك يكون أعلى من الأيام الهادئة.'
                : 'On high-habit days (70%+), your synced net balance trends higher.',
            kind: 'positive',
          ));
        }
      }
    }

    // 2. Finance savings rate insight
    final fin = store.myFinanceSummary;
    if (fin != null) {
      if (fin.savingsRatePct >= 25) {
        insights.add(SmartInsight(
          title: isAr ? 'معدل ادخار ممتاز' : 'Strong Savings Rate',
          body: isAr
              ? 'معدل ادخارك ${fin.savingsRatePct}% هذا الشهر — استمر بنفس الوتيرة.'
              : 'Your savings rate is ${fin.savingsRatePct}% this month — great discipline.',
          kind: 'positive',
        ));
      } else if (fin.netBalanceMinor < 0) {
        insights.add(SmartInsight(
          title: isAr ? 'تنبيه الميزانية' : 'Budget Watch',
          body: isAr
              ? 'صافي الشهر بالسالب حالياً. راجع المصروفات غير الضرورية في My Finance.'
              : 'Monthly net is currently negative. Review discretionary spend in My Finance.',
          kind: 'warning',
        ));
      }
    }

    // 3. Overdue tasks nudge
    final overdue = store.tasks
        .where((t) => !t.completed && t.dueDate.isNotEmpty && t.dueDate.compareTo(today) < 0)
        .length;
    if (overdue > 0) {
      insights.add(SmartInsight(
        title: isAr ? 'مهام متأخرة' : 'Overdue Tasks',
        body: isAr
            ? 'لديك $overdue مهمة متأخرة. أنجز أصغر واحدة الآن لكسر الجمود.'
            : 'You have $overdue overdue task${overdue == 1 ? '' : 's'}. Knock out the smallest one first.',
        kind: 'warning',
      ));
    }

    // 4. Learning momentum (CardMemo + Knowledge)
    final cm = store.cardMemoSummary;
    final kn = store.do7aKnowledgeSummary;
    if (cm != null && cm.wordsToday >= 15) {
      insights.add(SmartInsight(
        title: isAr ? 'زخم الإنجليزي' : 'English Momentum',
        body: isAr
            ? 'راجعت ${cm.wordsToday} كلمة اليوم (${cm.weeklyTotalItems} هذا الأسبوع)!'
            : '${cm.wordsToday} words reviewed today (${cm.weeklyTotalItems} this week)!',
        kind: 'positive',
      ));
    } else if (kn != null && kn.dueCards > 0) {
      insights.add(SmartInsight(
        title: isAr ? 'بطاقات المعرفة' : 'Knowledge Queue',
        body: isAr
            ? 'لديك ${kn.dueCards} بطاقة مستحقة للمراجعة في Do7a Knowledge.'
            : '${kn.dueCards} cards are waiting for review in Do7a Knowledge.',
        kind: 'info',
      ));
    }

    // Fallback encouraging insight if fresh app
    if (insights.isEmpty) {
      insights.add(SmartInsight(
        title: isAr ? 'تحليل محلي ذكي' : 'Local Insights Ready',
        body: isAr
            ? 'مع مزامنة التطبيقات الأربعة ستظهر هنا تلقائياً ارتباطات عاداتك وإنفاقك وتعلمك.'
            : 'As your 4 apps sync daily snapshots, real habit, money, and learning patterns appear here.',
        kind: 'info',
      ));
    }

    return insights.take(2).toList();
  }
}

class DailyBriefBuilder {
  const DailyBriefBuilder._();

  static DailyBrief build(HubStore store, {DateTime? now}) {
    final current = now ?? DateTime.now();
    final isMorning = current.hour < 17;
    final isAr = store.isAr;
    final today = DateUtil.todayISO();

    final topTasks = store.tasks
        .where((t) => !t.completed && (t.dueDate.isEmpty || t.dueDate.compareTo(today) <= 0))
        .take(3)
        .toList();

    final doneTasksToday = store.tasks
        .where((t) => t.completed && (t.completedAt?.startsWith(today) == true || t.dueDate == today))
        .length;

    final localStudyMins = store.studySessions
        .where((s) => s.date == today)
        .fold<int>(0, (sum, s) => sum + s.durationMinutes);
    final totalStudyMins = localStudyMins +
        (store.cardMemoSummary?.reviewMinutesToday ?? 0) +
        (store.do7aKnowledgeSummary?.studyMinutesToday ?? 0);

    final dueLocalCards = store.flashcards.where((c) => c.nextReviewDate.compareTo(today) <= 0).length;
    final dueKnowledgeCards = store.do7aKnowledgeSummary?.dueCards ?? 0;
    final dueLearningCount = dueLocalCards + dueKnowledgeCards;

    final upcomingBillsCount = (store.myFinanceSummary?.upcomingBillsCount ??
        store.bills.where((b) => !b.paid).length);

    return DailyBrief(
      isMorning: isMorning,
      title: isMorning
          ? (isAr ? 'موجز الصباح' : 'Morning Brief')
          : (isAr ? 'مراجعة المساء' : 'Evening Wind-down'),
      subtitle: isMorning
          ? (isAr
              ? '${topTasks.length} أولويات • $dueLearningCount بطاقات • $upcomingBillsCount فواتير'
              : '${topTasks.length} priorities • $dueLearningCount due cards • $upcomingBillsCount bills')
          : (isAr
              ? 'أنجزت $doneTasksToday مهام و$totalStudyMins دقيقة تعلم اليوم'
              : '$doneTasksToday tasks done & ${totalStudyMins}m learned today'),
      topTasks: topTasks,
      dueLearningCount: dueLearningCount,
      upcomingBillsCount: upcomingBillsCount,
      doneTasksToday: doneTasksToday,
      studyMinutesToday: totalStudyMins,
      eveningPrompt: isAr
          ? 'ما أهم إنجاز أو درس تتذكره من يومك؟'
          : 'What is one win or lesson worth keeping from today?',
    );
  }
}
