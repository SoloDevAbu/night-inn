import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/entitlement/entitlements.dart';
import 'package:night_inn/features/paywall/paywall.dart';
import 'package:night_inn/features/paywall/plus_store.dart';

import '../../support/app_harness.dart';
import 'support.dart';

void main() {
  late Phone phone;
  setUp(() => phone = Phone());

  Future<ProviderContainer> open(
    WidgetTester tester, {
    String location = paywallLocation,
    bool hasStore = true,
    bool wasUsed = false,
    Size size = const Size(360, 1100),
    double textScale = 1,
  }) async {
    final container = await phone.start(hasStore: hasStore, wasUsed: wasUsed);
    await pumpApp(
      tester,
      container,
      location: location,
      size: size,
      textScale: textScale,
    );
    await tester.pumpAndSettle();
    return container;
  }

  Future<void> tap(WidgetTester tester, String label) async {
    // The list builds only what is near the screen.
    await tester.scrollUntilVisible(find.text(label), 100);
    await tester.pumpAndSettle();
    await tester.tap(find.text(label));
    await tester.pumpAndSettle();
  }

  /// Lets the message at the bottom go away.
  Future<void> waitForToast(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 5));

  Future<void> expectImage(String name) => expectLater(
    find.byType(WidgetsApp),
    matchesGoldenFile('goldens/$name.png'),
  );

  testWidgets('starts a free trial from the settings', (tester) async {
    await open(tester, location: '/settings');
    await tap(tester, 'Night Inn Plus');
    expect(
      find.text(
        r'Free for 7 days, then $29.99 a year. It renews by itself until you '
        'cancel. Cancel in Google Play before the free time is over, and you '
        'pay nothing.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('pretend shop'), findsOneWidget);
    await expectImage('plans');

    await tap(tester, 'Try it free for 7 days');
    expect(phone.store.log.last, 'buy yearly');
    expect(find.textContaining('Welcome to Plus!'), findsOneWidget);
    expect(find.text('Pick a plan'), findsNothing);
    await waitForToast(tester);
    expect(find.text('Your free time lasts until 4 Jan 2027.'), findsOneWidget);
    await expectImage('trial');
    expect(
      phone.analytics.sent.where((event) => event.name == 'paywall_shown'),
      hasLength(1),
    );
  });

  testWidgets('buys the plan that was picked', (tester) async {
    await open(tester);
    await tap(tester, 'Monthly');
    expect(find.textContaining(r'then $4.99 a month'), findsOneWidget);
    await tap(tester, 'Try it free for 7 days');
    expect(phone.store.log.last, 'buy monthly');
    await waitForToast(tester);
  });

  testWidgets('promises no trial to who already had one', (tester) async {
    phone.store.plans = [yearlyWithoutTrial];
    await open(tester);
    expect(
      find.textContaining('₹1,999.00 a year, paid now. It renews by itself'),
      findsOneWidget,
    );
    expect(find.textContaining('free for'), findsNothing);
    await tap(tester, 'Subscribe');
    await waitForToast(tester);
    expect(
      find.text('Your yearly plan is paid until 28 Dec 2027.'),
      findsOneWidget,
    );
  });

  testWidgets('says nothing when the user cancels', (tester) async {
    phone.store.nextBuy = const Cancelled();
    await open(tester);
    await tap(tester, 'Try it free for 7 days');
    expect(find.text('Try it free for 7 days'), findsOneWidget);
    expect(find.textContaining('trouble'), findsNothing);
  });

  testWidgets('says that a payment is on its way', (tester) async {
    phone.store.nextBuy = const Pending();
    await open(tester);
    await tap(tester, 'Try it free for 7 days');
    expect(find.textContaining('still on its way'), findsOneWidget);
    await waitForToast(tester);
  });

  testWidgets('a purchase that unlocks nothing is a problem', (tester) async {
    phone.store.nextBuy = Answer(Entitlements(checkedAt: monday));
    await open(tester);
    await tap(tester, 'Try it free for 7 days');
    expect(find.textContaining('The shop has trouble.'), findsOneWidget);
    await waitForToast(tester);
  });

  testWidgets('can try again without a connection', (tester) async {
    phone.store.problem = StoreProblem.offline;
    await open(tester);
    expect(find.textContaining('No connection to the shop.'), findsOneWidget);
    await expectImage('offline');
    phone.store.problem = null;
    await tap(tester, 'Try again');
    expect(find.text('Yearly'), findsOneWidget);
  });

  testWidgets('restores a plan, or says that there is none', (tester) async {
    phone.store.isKnown = false;
    await open(tester);
    await tap(tester, 'Restore purchases');
    expect(find.textContaining('has no plan'), findsOneWidget);
    await waitForToast(tester);

    phone.store.bought = phone.plan(PlanKind.monthly, days: 20);
    await tap(tester, 'Restore purchases');
    expect(find.textContaining('Welcome back!'), findsOneWidget);
    await waitForToast(tester);
    expect(
      find.text('Your monthly plan is paid until 17 Jan 2027.'),
      findsOneWidget,
    );
  });

  testWidgets('leads to Google Play to cancel', (tester) async {
    phone.store.bought = phone.plan(PlanKind.yearly, days: 20);
    await open(tester, wasUsed: true);
    await tap(tester, 'Manage in Google Play');
    expect(phone.links.single.host, 'play.google.com');

    phone.canOpenLinks = false;
    await tap(tester, 'Manage in Google Play');
    expect(find.textContaining('Google Play did not open.'), findsOneWidget);
    await waitForToast(tester);
  });

  testWidgets('says that a renewal could not be checked', (tester) async {
    phone.store.bought = phone.plan(PlanKind.yearly, days: 20);
    await open(tester, wasUsed: true);
    phone
      ..time = monday.add(const Duration(days: 21))
      ..store.problem = StoreProblem.offline;
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(find.textContaining('We could not check yet'), findsOneWidget);
  });

  testWidgets('sells nothing in a release without the key', (tester) async {
    await open(tester, location: '/settings', hasStore: false);
    expect(find.text('Not for sale in this version yet'), findsOneWidget);
    await tap(tester, 'Night Inn Plus');
    expect(find.text('Always free'), findsNothing);
    expect(
      phone.analytics.sent,
      isNot(contains(const AnalyticsEvent.paywallShown())),
    );
  });

  testWidgets('fits a small phone with text at twice the size', (tester) async {
    await open(tester, size: const Size(320, 480), textScale: 2);
    await tap(tester, 'Try it free for 7 days');
    await waitForToast(tester);
    await tester.scrollUntilVisible(find.text('Manage in Google Play'), -100);
    expect(find.byType(PixelScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
