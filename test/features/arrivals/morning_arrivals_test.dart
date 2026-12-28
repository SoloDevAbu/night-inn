import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/features/arrivals/arrivals.dart';
import 'package:night_inn/features/guests/guests.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/sleep/sleep.dart';

import '../../domain/support.dart';
import '../../support/app_harness.dart';
import '../guests/support.dart';
import 'support.dart';

void main() {
  late DateTime now;
  setUp(() => now = morningOf());

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump();
    }
  }

  /// The morning after [night], with everything that runs in the app.
  Future<ProviderContainer> show(
    WidgetTester tester,
    Night night, {
    Future<void> Function(ProviderContainer container)? prepare,
    GuestCatalog Function()? catalog,
    double textScale = 1,
  }) async {
    final assets = (await tester.runAsync(testGuestAssets))!;
    final container = await arrivalsContainer(
      now: () => now,
      nights: [night],
      catalog: catalog,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const SizedBox(),
          routes: [
            morningRoute([arrivalsMorningPart]),
            guestsRoute,
          ],
        ),
      ],
      overrides: [guestAssetsProvider.overrideWithValue(assets)],
    );
    await prepare?.call(container);
    container.startSettler();
    await pumpApp(
      tester,
      container,
      location: morningLocation(night.id),
      textScale: textScale,
    );
    await settle(tester);
    // The picture is decoded outside of the test's own time.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await settle(tester);
    return container;
  }

  Future<List<Guest>> guestsOf(
    ProviderContainer container,
    Night night,
  ) async => [
    for (final id in (await container.result(night))!.guestIds)
      testCatalog[id]!.guest,
  ];

  testWidgets('shows who came and what the night paid', (tester) async {
    final night = finishedNight();
    final container = await show(tester, night);
    final guests = await guestsOf(container, night);
    expect(guests, isNotEmpty);
    for (final guest in guests) {
      expect(find.text(guest.name), findsOneWidget);
    }
    expect(find.textContaining('first visit'), findsNWidgets(guests.length));
    final coins = (await container.result(night))!.coins;
    expect(find.text('$coins coins'), findsOneWidget);
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/arrivals.png'),
    );

    await tester.tap(find.text(guests.first.name));
    await settle(tester);
    expect(
      container.read(routerProvider).state.uri.path,
      '/guests/${guests.first.id}',
    );
    expect(find.text(guests.first.story), findsOneWidget);
  });

  testWidgets('knows guests who came before', (tester) async {
    final night = finishedNight();
    await show(
      tester,
      night,
      prepare: (container) => container
          .read(guestBookRepositoryProvider)
          .change(
            (book) => testCatalog.guests.fold(
              book,
              (book, guest) => book.welcome(guest.id, plannedNight(-3).date),
            ),
          ),
    );
    expect(find.textContaining('back again'), findsWidgets);
    expect(find.textContaining('first visit'), findsNothing);
  });

  testWidgets('does not guess about a guest who is not in the book', (
    tester,
  ) async {
    final night = finishedNight();
    await show(
      tester,
      night,
      prepare: (container) async {
        await container
            .read(gameRepositoryProvider)
            .settle(
              night.id,
              now: now,
              catalog: testCatalog.guests,
              activeEventIds: const {},
            );
        // As after restoring an older backup.
        final db = container.read(databaseProvider);
        await db.delete(db.guestEntries).go();
      },
    );
    expect(find.textContaining('coins'), findsOneWidget);
    expect(find.textContaining('back again'), findsNothing);
    expect(find.textContaining('first visit'), findsNothing);
  });

  testWidgets('a haunted night still pays a little', (tester) async {
    final night = finishedNight(
      late: const Duration(hours: 3),
      asleep: const Duration(hours: 1, minutes: 30),
      slips: 9,
    );
    final container = await show(tester, night);
    expect(find.textContaining('Nobody checked in'), findsOneWidget);
    final coins = (await container.result(night))!.coins;
    expect(coins, isPositive);
    expect(find.text('$coins coins'), findsOneWidget);
  });

  testWidgets('says when a night brings nothing', (tester) async {
    await show(
      tester,
      finishedNight(),
      prepare: (container) => container
          .read(streakRepositoryProvider)
          .change((streak) => streak.excuse(plannedNight(1))),
    );
    expect(find.textContaining('paid for already'), findsOneWidget);
    expect(find.textContaining('coins'), findsNothing);
  });

  testWidgets('says when guests come to someone who is up early', (
    tester,
  ) async {
    final plan = plannedNight();
    now = plan.wakeTime.subtract(const Duration(hours: 3));
    final night = Night.open(id: 'night', plan: plan, at: plan.bedtime);
    await show(tester, night.close(now));
    expect(find.textContaining('opens at 5:30 AM'), findsOneWidget);

    now = plan.wakeTime.subtract(Night.earlyWake);
    await tester.pump(const Duration(minutes: 90));
    await settle(tester);
    expect(find.textContaining('opens at'), findsNothing);
    expect(find.textContaining('first visit'), findsWidgets);
  });

  testWidgets('offers to try again', (tester) async {
    var isBroken = true;
    final night = finishedNight();
    final container = await show(
      tester,
      night,
      catalog: () =>
          isBroken ? throw const FormatException('broken') : testCatalog,
    );
    // Once from the provider and once from the settler.
    while (tester.takeException() != null) {}
    expect(find.textContaining('The front door is stuck'), findsOneWidget);

    isBroken = false;
    await tester.tap(find.text('Try the door again'));
    await settle(tester);
    expect(find.textContaining('front door'), findsNothing);
    final guests = await guestsOf(container, night);
    expect(find.text(guests.first.name), findsOneWidget);
  });

  testWidgets('counts guests that this version does not know', (tester) async {
    final night = finishedNight();
    await show(
      tester,
      night,
      prepare: (container) async {
        // Settled by a newer version of the app.
        await container
            .read(gameRepositoryProvider)
            .settle(
              night.id,
              now: now,
              catalog: catalog,
              activeEventIds: const {},
            );
      },
    );
    expect(find.textContaining('checked in.'), findsOneWidget);
    expect(find.textContaining('coins'), findsOneWidget);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    await show(tester, finishedNight(), textScale: 2);
    expect(tester.takeException(), isNull);
  });
}
