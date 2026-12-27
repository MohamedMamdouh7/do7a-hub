import 'dart:convert';
import 'package:do7a_hub/core/data/external_bridge.dart';
import 'package:do7a_hub/core/data/hub_store.dart';
import 'package:do7a_hub/core/models/hub_summaries.dart';
import 'package:do7a_hub/core/utils/life_insights.dart';
import 'package:do7a_hub/core/utils/money.dart';
import 'package:do7a_hub/main.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('Money minor unit parsing and formatting', () {
    expect(Money.parseMajorToMinor('125.50'), 12550);
    expect(Money.parseMajorToMinor('1,200'), 120000);
    expect(Money.formatMinor(12550, currency: 'EGP'), '125.50 EGP');
    expect(Money.formatMinor(12550, currency: 'EGP', privacyHidden: true), '•••• EGP');
  });

  test('ExternalAppBridge parses Habit360-Personal JSON with Freeze (-2)', () {
    final sample = jsonEncode({
      'habits': [
        {'id': 'h1', 'title': 'Read 20m', 'category': 'Learning'},
      ],
      'logs': {
        'h1': {'2026-12-25': 1, '2026-12-24': -2},
      },
      'todos': [
        {'id': 't1', 'title': 'Sync backup', 'completed': false},
      ],
    });
    final res = ExternalAppBridge.parseHabit360Backup(sample, 'test');
    expect(res.error, isNull);
    expect(res.habits.length, 1);
    expect(res.logs.length, 2);
    expect(res.logs.any((l) => l.status == 'skip'), isTrue);
    expect(res.logs.any((l) => l.status == 'done'), isTrue);
    expect(res.tasks.length, 1);
  });

  test('ExternalAppBridge parses Finance CSV into exact integer minor units', () {
    const csv = 'date,type,amount,category,title\n'
        '2026-12-25,expense,125.75,Food,Lunch\n'
        '2026-12-24,income,5000,Freelance,Project';
    final res = ExternalAppBridge.parseFinanceImport(csv, currency: 'EGP', deviceId: 'test');
    expect(res.error, isNull);
    expect(res.transactions.length, 2);
    expect(res.transactions[0].amountMinor, 12575);
    expect(res.transactions[0].type, 'expense');
    expect(res.transactions[1].amountMinor, 500000);
    expect(res.transactions[1].type, 'income');
  });

  test('Golden Hybrid v1 summary ingestion & hash deduplication', () async {
    final store = HubStore();
    await store.init();

    final finJson = jsonEncode({
      'schemaVersion': 1,
      'app': 'my_finance',
      'updatedAt': '2026-12-26T04:00:00Z',
      'month': '2026-12',
      'currency': 'EGP',
      'incomeMinor': 2500000,
      'expenseMinor': 1000000,
      'netBalanceMinor': 1500000,
      'savingsRatePct': 60,
      'upcomingBillsCount': 1,
    });
    final r1 = await store.applyExternalSummaryJson(finJson);
    expect(r1.status, 'updated');
    expect(store.myFinanceSummary?.netBalanceMinor, 1500000);

    // Same fields, different updatedAt -> skipped via deterministic hash
    final finSameFields = jsonEncode({
      'schemaVersion': 1,
      'app': 'my_finance',
      'updatedAt': '2026-12-26T05:00:00Z',
      'month': '2026-12',
      'currency': 'EGP',
      'incomeMinor': 2500000,
      'expenseMinor': 1000000,
      'netBalanceMinor': 1500000,
      'savingsRatePct': 60,
      'upcomingBillsCount': 1,
    });
    final r2 = await store.applyExternalSummaryJson(finSameFields);
    expect(r2.status, 'unchanged');

    // CardMemo & Habits360
    final cmRes = await store.applyExternalSummaryJson(jsonEncode(CardMemoSummary.fromJson({
      'date': '2026-12-26',
      'wordsToday': 20,
      'videosToday': 2,
      'grammarToday': 1,
      'reviewMinutesToday': 30,
      'weeklyTotalItems': 110,
    }).toJson()));
    expect(cmRes.status, 'updated');

    final habRes = await store.applyExternalSummaryJson(jsonEncode(Habits360Summary.fromJson({
      'date': '2026-12-26',
      'totalHabits': 6,
      'doneToday': 4,
      'skippedToday': 1,
      'completionPct': 80,
      'bestStreak': 12,
    }).toJson()));
    expect(habRes.status, 'updated');

    // Do7a Knowledge ingestion & hash dedup
    final knJson = jsonEncode({
      'schemaVersion': 1,
      'app': 'do7a_knowledge',
      'updatedAt': '2026-12-26T06:00:00Z',
      'date': '2026-12-26',
      'totalNotes': 42,
      'notesToday': 3,
      'tracksCount': 5,
      'dueCards': 7,
      'studyMinutesToday': 45,
    });
    final knRes1 = await store.applyExternalSummaryJson(knJson);
    expect(knRes1.status, 'updated');
    expect(store.do7aKnowledgeSummary?.totalNotes, 42);

    final knSameFields = jsonEncode({
      'schemaVersion': 1,
      'app': 'do7a_knowledge',
      'updatedAt': '2026-12-26T07:00:00Z',
      'date': '2026-12-26',
      'totalNotes': 42,
      'notesToday': 3,
      'tracksCount': 5,
      'dueCards': 7,
      'studyMinutesToday': 45,
    });
    final knRes2 = await store.applyExternalSummaryJson(knSameFields);
    expect(knRes2.status, 'unchanged');
  });

  testWidgets('Do7aHubApp renders home shell with Connected Apps Hub', (tester) async {
    final store = HubStore();
    await tester.pumpWidget(Do7aHubApp(store: store));
    await tester.pump();
    expect(find.text('Do7a Hub'), findsWidgets);
    expect(find.text('My Finance'), findsOneWidget);
    expect(find.text('Habits360'), findsOneWidget);
    expect(find.text('CardMemo'), findsOneWidget);
    expect(find.text('Do7a Knowledge'), findsOneWidget);
  });

  test('Subject supports custom targetHours, edit, and soft delete', () async {
    final store = HubStore();
    await store.init();
    await store.addSubject(name: 'Dart', courseName: 'Core', targetHours: 35);
    expect(store.subjects.length, 1);
    final id = store.subjects.first.id;
    expect(store.subjects.first.targetHours, 35);

    await store.updateSubject(
      id: id,
      name: 'Flutter',
      courseName: 'Advanced',
      targetHours: 50,
      completedHours: 12.5,
    );
    expect(store.subjects.first.name, 'Flutter');
    expect(store.subjects.first.targetHours, 50);
    expect(store.subjects.first.completedHours, 12.5);

    await store.deleteSubject(id);
    expect(store.subjects, isEmpty);
  });

  test('LifePulseEngine, SmartInsights, and DailyBrief compute safely', () async {
    final store = HubStore();
    await store.init();
    final pulse = LifePulseEngine.compute(store);
    expect(pulse.score, inInclusiveRange(0, 100));
    expect(pulse.reason, isNotEmpty);

    final insights = SmartInsightsEngine.generate(store);
    expect(insights, isNotEmpty);

    final morning = DailyBriefBuilder.build(store, now: DateTime(2026, 12, 26, 9, 0));
    expect(morning.isMorning, isTrue);

    final evening = DailyBriefBuilder.build(store, now: DateTime(2026, 12, 26, 20, 0));
    expect(evening.isMorning, isFalse);
  });

  test('Goal edit, milestones auto-progress, and delete work properly', () async {
    final store = HubStore();
    await store.init();
    await store.addGoal(title: 'Ship v2', category: 'Career');
    expect(store.goals.length, 1);
    final gid = store.goals.first.id;

    await store.updateGoal(id: gid, title: 'Ship v2.0', category: 'Learning', targetDate: '2027-01-15');
    expect(store.goals.first.title, 'Ship v2.0');
    expect(store.goals.first.category, 'Learning');

    await store.addGoalMilestone(gid, 'Step 1');
    await store.addGoalMilestone(gid, 'Step 2');
    expect(store.goals.first.progress, 0);

    final m1 = store.goals.first.milestones.first.id;
    await store.toggleGoalMilestone(gid, m1);
    expect(store.goals.first.progress, 50);

    await store.deleteGoal(gid);
    expect(store.goals, isEmpty);
  });
}
