import 'dart:convert';
import 'package:do7a_hub/core/data/external_bridge.dart';
import 'package:do7a_hub/core/data/hub_store.dart';
import 'package:do7a_hub/core/utils/money.dart';
import 'package:do7a_hub/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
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

  testWidgets('Do7aHubApp renders home shell', (tester) async {
    final store = HubStore();
    await tester.pumpWidget(Do7aHubApp(store: store));
    await tester.pump();
    expect(find.text('Do7a Hub'), findsWidgets);
  });
}
