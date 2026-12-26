import '../models/models.dart';
import 'money.dart';

class DayActivity {
  const DayActivity({required this.date, required this.label, required this.score});
  final String date;
  final String label;
  final int score;
}

class ProgressStats {
  const ProgressStats({
    required this.xp,
    required this.level,
    required this.xpInLevel,
    required this.xpPerLevel,
    required this.levelPct,
    required this.streakDays,
    required this.todayScorePct,
    required this.weeklySeries,
  });

  final int xp;
  final int level;
  final int xpInLevel;
  final int xpPerLevel;
  final int levelPct;
  final int streakDays;
  final int todayScorePct;
  final List<DayActivity> weeklySeries;

  static const int perLevel = 250;

  static ProgressStats compute({
    required List<TaskRecord> tasks,
    required List<HabitLogRecord> habitLogs,
    required List<StudySessionRecord> sessions,
    required List<WorkoutRecord> workouts,
    required int totalHabits,
    required bool isAr,
  }) {
    final completedTasks = tasks.where((t) => t.deletedAt == null && t.completed).toList();
    final doneLogs = habitLogs.where((l) => l.deletedAt == null && l.completed).toList();
    final validSessions = sessions.where((s) => s.deletedAt == null).toList();
    final validWorkouts = workouts.where((w) => w.deletedAt == null).toList();

    final xp = completedTasks.length * 15 +
        doneLogs.length * 10 +
        validSessions.length * 20 +
        validWorkouts.length * 25;

    final level = (xp ~/ perLevel) + 1;
    final xpInLevel = xp % perLevel;
    final levelPct = ((xpInLevel / perLevel) * 100).round();

    final activity = <String, int>{};
    void bump(String date, int amount) {
      if (date.isEmpty) return;
      activity[date] = (activity[date] ?? 0) + amount;
    }

    for (final t in completedTasks) {
      final d = t.completedAt != null && t.completedAt!.length >= 10
          ? t.completedAt!.substring(0, 10)
          : t.dueDate;
      bump(d, 1);
    }
    for (final l in doneLogs) {
      bump(l.date, 1);
    }
    for (final s in validSessions) {
      bump(s.date, 2);
    }
    for (final w in validWorkouts) {
      bump(w.date, 2);
    }

    final today = DateUtil.todayISO();
    var streak = 0;
    var cursor = today;
    for (var i = 0; i < 365; i++) {
      if ((activity[cursor] ?? 0) > 0) {
        streak++;
        cursor = DateUtil.addDaysISO(cursor, -1);
      } else if (i == 0) {
        cursor = DateUtil.addDaysISO(cursor, -1);
      } else {
        break;
      }
    }

    final weekly = <DayActivity>[];
    for (var i = 6; i >= 0; i--) {
      final d = DateUtil.addDaysISO(today, -i);
      weekly.add(DayActivity(
        date: d,
        label: DateUtil.shortWeekday(d, isAr),
        score: activity[d] ?? 0,
      ));
    }

    final todayDoneHabits = doneLogs.where((l) => l.date == today).length;
    final todayTasksDue =
        tasks.where((t) => t.deletedAt == null && (t.dueDate.isEmpty || t.dueDate.compareTo(today) <= 0)).toList();
    final todayTasksDone = todayTasksDue.where((t) => t.completed).length;

    final denom = totalHabits + todayTasksDue.length;
    final todayScorePct = denom > 0 ? (((todayDoneHabits + todayTasksDone) / denom) * 100).round().clamp(0, 100) : 0;

    return ProgressStats(
      xp: xp,
      level: level,
      xpInLevel: xpInLevel,
      xpPerLevel: perLevel,
      levelPct: levelPct,
      streakDays: streak,
      todayScorePct: todayScorePct,
      weeklySeries: weekly,
    );
  }
}
