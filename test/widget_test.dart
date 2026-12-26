import 'package:do7a_hub/core/data/hub_store.dart';
import 'package:do7a_hub/core/utils/money.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:do7a_hub/main.dart';

void main() {
  test('Money minor unit parsing and formatting', () {
    expect(Money.parseMajorToMinor('125.50'), 12550);
    expect(Money.parseMajorToMinor('1,200'), 120000);
    expect(Money.formatMinor(12550, currency: 'EGP'), '125.50 EGP');
    expect(Money.formatMinor(12550, currency: 'EGP', privacyHidden: true), '•••• EGP');
  });

  testWidgets('Do7aHubApp renders home shell', (tester) async {
    final store = HubStore();
    await tester.pumpWidget(Do7aHubApp(store: store));
    await tester.pump();
    expect(find.text('Do7a Hub'), findsWidgets);
  });
}
