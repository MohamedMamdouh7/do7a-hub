import 'package:do7a_hub/core/data/hub_store.dart';
import 'package:do7a_hub/core/models/goals_models.dart';
import 'package:do7a_hub/core/utils/goals_progress_engine.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Seeds 8 customizable Life Areas and default templates', () async {
    final store = HubStore();
    await store.init();
    expect(store.lifeAreas.length, 8);
    expect(store.goalTemplates.length, greaterThanOrEqualTo(5));

    await store.addLifeArea(name: 'Hobbies', nameAr: 'الهوايات', colorHex: '#FF9900');
    expect(store.lifeAreas.length, 9);

    final added = store.lifeAreas.last;
    await store.updateLifeArea(id: added.id, archived: true);
    expect(store.activeLifeAreas.any((a) => a.id == added.id), isFalse);

    await store.updateLifeArea(id: added.id, archived: false);
    expect(store.activeLifeAreas.any((a) => a.id == added.id), isTrue);
  });

  test('ProgressEngine supports all 7 goal types safely including zero target', () async {
    final store = HubStore();
    await store.init();

    // Numeric
    final numGoal = await store.addGoalAdvanced(
      title: 'Save 100k',
      type: GoalType.numeric,
      metric: const GoalMetricConfig(currentValue: 25000, targetValue: 100000, unit: 'EGP'),
    );
    expect(numGoal.progress, 25);

    await store.setGoalCurrentValue(numGoal.id, 100000);
    expect(store.goals.firstWhere((g) => g.id == numGoal.id).progress, 100);
    expect(store.goals.firstWhere((g) => g.id == numGoal.id).status, GoalStatus.completed);

    // Zero target safety
    expect(GoalsProgressEngine.ratioPct(50, 0), 0);

    // Duration
    final durGoal = await store.addGoalAdvanced(
      title: 'Study 10 hours',
      type: GoalType.duration,
      metric: const GoalMetricConfig(currentValue: 5, targetValue: 10, unit: 'h'),
    );
    expect(durGoal.progress, 50);

    // Frequency
    final freqGoal = await store.addGoalAdvanced(
      title: 'Gym 4x/week',
      type: GoalType.frequency,
      metric: const GoalMetricConfig(currentValue: 3, targetValue: 4, unit: 'sessions'),
    );
    expect(freqGoal.progress, 75);

    // Weighted Milestones (weight 3 vs weight 1 -> 75% when heavy one done)
    final msGoal = await store.addGoalAdvanced(title: 'English B2', type: GoalType.milestone);
    await store.addWeightedMilestone(msGoal.id, title: 'Exam Prep', weight: 3);
    await store.addWeightedMilestone(msGoal.id, title: 'Light Review', weight: 1);
    final updatedMs = store.goals.firstWhere((g) => g.id == msGoal.id);
    await store.toggleWeightedMilestone(msGoal.id, updatedMs.weightedMilestones.first.id);
    expect(store.goals.firstWhere((g) => g.id == msGoal.id).progress, 75);

    // Boolean
    final boolGoal = await store.addGoalAdvanced(title: 'Run Marathon', type: GoalType.boolean);
    expect(boolGoal.progress, 0);
    await store.updateGoalAdvanced(id: boolGoal.id, status: GoalStatus.completed, manualProgress: 100);
    expect(store.goals.firstWhere((g) => g.id == boolGoal.id).progress, 100);

    // Checklist goal linked to tasks
    final clGoal = await store.addGoalAdvanced(title: 'Launch App', type: GoalType.checklist);
    await store.addGoalTask(goalId: clGoal.id, title: 'Task A');
    await store.addGoalTask(goalId: clGoal.id, title: 'Task B');
    final tA = store.tasks.firstWhere((t) => t.title == 'Task A');
    await store.toggleTask(tA.id);
    expect(store.goals.firstWhere((g) => g.id == clGoal.id).progress, 50);
  });

  test('Parent-child aggregation, circular parent & dependency prevention', () async {
    final store = HubStore();
    await store.init();

    final vision = await store.addGoalAdvanced(title: 'Vision', level: GoalHierarchyLevel.vision);
    final child1 = await store.addGoalAdvanced(title: 'Child 1', parentGoalId: vision.id, type: GoalType.percentage);
    final child2 = await store.addGoalAdvanced(title: 'Child 2', parentGoalId: vision.id, type: GoalType.percentage);

    await store.updateGoalAdvanced(id: child1.id, manualProgress: 100);
    await store.updateGoalAdvanced(id: child2.id, manualProgress: 50);
    expect(store.goals.firstWhere((g) => g.id == vision.id).progress, 75);

    // Attempt circular parent link (vision -> child1)
    final blocked = await store.updateGoalAdvanced(id: vision.id, parentGoalId: child1.id);
    expect(blocked, isFalse);

    // Dependencies cycle prevention
    final ok1 = await store.addGoalDependency(sourceGoalId: child1.id, dependsOnGoalId: child2.id);
    expect(ok1, isTrue);
    final badCycle = await store.addGoalDependency(sourceGoalId: child2.id, dependsOnGoalId: child1.id);
    expect(badCycle, isFalse);
  });

  test('Overdue detection, postpone history, archive/restore, reviews, journal, backup round-trip', () async {
    final store = HubStore();
    await store.init();

    final g = await store.addGoalAdvanced(title: 'Ship Feature', targetDate: '2020-01-01');
    expect(GoalsProgressEngine.isOverdue(g, '2026-12-27'), isTrue);
    expect(g.status, GoalStatus.active); // Never auto-cancelled

    await store.updateGoalAdvanced(id: g.id, targetDate: '2027-01-15');
    expect(store.goals.firstWhere((x) => x.id == g.id).postponeHistory, isNotEmpty);

    await store.archiveGoal(g.id);
    expect(store.goals.firstWhere((x) => x.id == g.id).status, GoalStatus.archived);
    await store.restoreGoal(g.id);
    expect(store.goals.firstWhere((x) => x.id == g.id).status, GoalStatus.active);

    await store.saveReview(periodType: 'weekly', periodKey: '2026-W52', wins: 'Shipped Goals v2');
    await store.addJournalEntry(title: 'Day 1', body: 'Great focus', goalId: g.id);
    await store.addVisionItem(title: 'Financial Freedom', caption: 'Stay consistent');
    await store.addProject(title: 'Mobile Release', parentGoalId: g.id);

    // Full backup round-trip
    final backup = await store.exportBackupString();
    final store2 = HubStore();
    await store2.init();
    final restored = await store2.importBackupString(backup);
    expect(restored, isTrue);
    expect(store2.goals.any((x) => x.title == 'Ship Feature'), isTrue);
    expect(store2.reviews.length, 1);
    expect(store2.journalEntries.length, 1);
    expect(store2.visionItems.length, 1);
    expect(store2.projects.length, 1);
    expect(store2.goalHistory, isNotEmpty);
  });

  test('autoSyncLinkedGoals updates linked goals and importGoalsJson merges safely', () async {
    final store = HubStore();
    await store.init();
    await store.loadSampleExternalSummaries();

    final finGoal = await store.addGoalAdvanced(
      title: 'Save Target',
      type: GoalType.numeric,
      metric: const GoalMetricConfig(currentValue: 0, targetValue: 100000, unit: 'EGP'),
      linkedModule: 'finance',
    );
    final habGoal = await store.addGoalAdvanced(
      title: 'Daily Habits Goal',
      type: GoalType.percentage,
      linkedModule: 'habits',
    );

    final updatedCount = await store.autoSyncLinkedGoals();
    expect(updatedCount, greaterThanOrEqualTo(2));
    expect(store.goals.firstWhere((g) => g.id == finGoal.id).metric.currentValue, greaterThan(0));
    expect(store.goals.firstWhere((g) => g.id == habGoal.id).progress, greaterThan(0));

    final exported = store.exportGoalsJson();
    final store2 = HubStore();
    await store2.init();
    final ok = await store2.importGoalsJson(exported);
    expect(ok, isTrue);
    expect(store2.goals.any((g) => g.title == 'Save Target'), isTrue);
  });
}
