import '../models/goals_models.dart';
import '../models/models.dart';

/// Centralized, pure Dart progress calculation & validation engine for Do7a Hub Goals.
class GoalsProgressEngine {
  const GoalsProgressEngine._();

  /// Safely calculates a percentage (0..100, or higher only when allowOverflow is true).
  static int ratioPct(double current, double target, {bool allowOverflow = false}) {
    if (target <= 0 || current.isNaN || target.isNaN || current.isInfinite || target.isInfinite) {
      return 0;
    }
    final raw = (current / target) * 100.0;
    if (allowOverflow) return raw < 0 ? 0 : raw.round();
    return raw.clamp(0.0, 100.0).round();
  }

  /// Calculates weighted milestone progress (0..100).
  static int weightedMilestonesPct(List<WeightedMilestone> items) {
    if (items.isEmpty) return 0;
    final totalWeight = items.fold<double>(0, (s, m) => s + (m.weight > 0 ? m.weight : 1));
    if (totalWeight <= 0) return 0;
    final doneWeight = items
        .where((m) => m.done)
        .fold<double>(0, (s, m) => s + (m.weight > 0 ? m.weight : 1));
    return ratioPct(doneWeight, totalWeight);
  }

  /// Calculates legacy MilestoneItem progress (equal weights).
  static int legacyMilestonesPct(List<MilestoneItem> items) {
    if (items.isEmpty) return 0;
    final doneCount = items.where((m) => m.done).length;
    return ratioPct(doneCount.toDouble(), items.length.toDouble());
  }

  /// Calculates linked task completion progress (separate from goal progress!).
  static int checklistTasksPct(List<TaskRecord> tasks) {
    if (tasks.isEmpty) return 0;
    final doneCount = tasks.where((t) => t.completed).length;
    return ratioPct(doneCount.toDouble(), tasks.length.toDouble());
  }

  /// Calculates progress for a single goal across all 7 measurement types.
  static int computeGoalProgress(
    GoalRecord goal, {
    required List<GoalRecord> allGoals,
    required List<TaskRecord> allTasks,
  }) {
    // 1. If this goal has active child goals, parent progress is always computed from children.
    final children = allGoals
        .where((g) => g.deletedAt == null && g.parentGoalId == goal.id && g.status != GoalStatus.cancelled && g.status != GoalStatus.archived)
        .toList();
    if (children.isNotEmpty) {
      final totalWeight = children.fold<double>(0, (s, c) => s + (c.weight > 0 ? c.weight : 1));
      if (totalWeight <= 0) return 0;
      final sum = children.fold<double>(0, (s, c) {
        final cp = computeGoalProgress(c, allGoals: allGoals, allTasks: allTasks);
        return s + cp * (c.weight > 0 ? c.weight : 1);
      });
      return (sum / totalWeight).clamp(0, 100).round();
    }

    // 2. Otherwise compute according to configured GoalType.
    final linkedTasks = allTasks.where((t) => t.deletedAt == null && t.goalId == goal.id).toList();
    final metric = goal.metric;
    return switch (goal.type) {
      GoalType.checklist => linkedTasks.isNotEmpty ? checklistTasksPct(linkedTasks) : goal.progress.clamp(0, 100),
      GoalType.numeric || GoalType.duration || GoalType.frequency => ratioPct(
          metric.currentValue,
          metric.targetValue,
          allowOverflow: metric.allowOverflow,
        ),
      GoalType.milestone => goal.weightedMilestones.isNotEmpty
          ? weightedMilestonesPct(goal.weightedMilestones)
          : (goal.milestones.isNotEmpty ? legacyMilestonesPct(goal.milestones) : goal.progress.clamp(0, 100)),
      GoalType.boolean => goal.progress >= 100 || goal.status == GoalStatus.completed ? 100 : 0,
      GoalType.percentage => goal.progress.clamp(0, 100),
    };
  }

  /// Calculates project progress from weighted milestones (if present) or linked tasks.
  static int computeProjectProgress(ProjectRecord project, List<TaskRecord> tasks) {
    if (project.milestones.isNotEmpty) return weightedMilestonesPct(project.milestones);
    final linked = tasks.where((t) => t.deletedAt == null && t.goalId == project.id).toList();
    return checklistTasksPct(linked);
  }

  /// Prevents circular parent-child relationships in goal hierarchy.
  static bool wouldCreateParentCycle(List<GoalRecord> goals, String goalId, String? newParentId) {
    if (newParentId == null || newParentId.isEmpty) return false;
    if (newParentId == goalId) return true;
    final byId = {for (final g in goals) g.id: g};
    var cursor = newParentId;
    final visited = <String>{goalId};
    while (cursor.isNotEmpty) {
      if (visited.contains(cursor)) return true;
      visited.add(cursor);
      final next = byId[cursor]?.parentGoalId;
      if (next == null || next.isEmpty) break;
      cursor = next;
    }
    return false;
  }

  /// Prevents circular dependencies between goals/milestones.
  static bool wouldCreateDependencyCycle(List<GoalRelationRecord> relations, String sourceId, String targetId) {
    if (sourceId == targetId) return true;
    final adj = <String, List<String>>{};
    for (final r in relations) {
      adj.putIfAbsent(r.sourceId, () => []).add(r.targetId);
    }
    final stack = <String>[targetId];
    final visited = <String>{};
    while (stack.isNotEmpty) {
      final curr = stack.removeLast();
      if (curr == sourceId) return true;
      if (!visited.add(curr)) continue;
      stack.addAll(adj[curr] ?? const []);
    }
    return false;
  }

  /// Detects overdue goals without ever auto-cancelling them.
  static bool isOverdue(GoalRecord goal, String todayIso) {
    if (goal.targetDate.isEmpty) return false;
    if (goal.status == GoalStatus.completed ||
        goal.status == GoalStatus.cancelled ||
        goal.status == GoalStatus.archived) {
      return false;
    }
    return goal.targetDate.compareTo(todayIso) < 0;
  }

  /// Remaining days label (positive = left, negative = overdue).
  static String remainingLabel(String targetDateIso, String todayIso, bool isAr) {
    if (targetDateIso.isEmpty) return '';
    final t = DateTime.tryParse(targetDateIso);
    final n = DateTime.tryParse(todayIso);
    if (t == null || n == null) return targetDateIso;
    final diff = DateTime(t.year, t.month, t.day).difference(DateTime(n.year, n.month, n.day)).inDays;
    if (diff == 0) return isAr ? 'اليوم' : 'Due today';
    if (diff > 0) return isAr ? 'متبقي $diff يوم' : '${diff}d left';
    final over = diff.abs();
    return isAr ? 'متأخر $over يوم' : '${over}d overdue';
  }

  /// Overall active life progress (average of active goals).
  static int computeOverallLifeProgress(List<GoalRecord> goals, List<TaskRecord> tasks) {
    final active = goals
        .where((g) => g.deletedAt == null && g.status == GoalStatus.active && (g.parentGoalId == null || g.parentGoalId!.isEmpty))
        .toList();
    if (active.isEmpty) return 0;
    final sum = active.fold<int>(0, (s, g) => s + computeGoalProgress(g, allGoals: goals, allTasks: tasks));
    return (sum / active.length).round().clamp(0, 100);
  }

  /// Progress for a specific Life Area (active + completed goals).
  static int computeAreaProgress(String areaId, List<GoalRecord> goals, List<TaskRecord> tasks) {
    final areaGoals = goals
        .where((g) => g.deletedAt == null && g.lifeAreaId == areaId && g.status != GoalStatus.cancelled && g.status != GoalStatus.archived)
        .toList();
    if (areaGoals.isEmpty) return 0;
    final sum = areaGoals.fold<int>(0, (s, g) => s + computeGoalProgress(g, allGoals: goals, allTasks: tasks));
    return (sum / areaGoals.length).round().clamp(0, 100);
  }
}
