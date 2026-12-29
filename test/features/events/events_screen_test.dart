import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/events/events.dart';
import 'package:night_inn/features/guests/guests.dart';
import 'package:night_inn/features/inn/inn.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';

import '../../domain/support.dart';
import '../../game/inn/support.dart';
import '../../support/app_harness.dart';
import '../economy/support.dart';
import '../guests/support.dart';
import 'support.dart';

void main() {
  late InnSprites sprites;
  setUpAll(() async => sprites = await loadSprites());
  tearDownAll(() => sprites.dispose());

  late DateTime now;
  setUp(() => now = DateTime.utc(2026, 12, 28, 16));

  Future<ProviderContainer> open(
    WidgetTester tester, {
    EventCalendar Function()? calendar,
    double textScale = 1,
    Size size = const Size(360, 780),
  }) async {
    final container = await createTestContainer(
      now: () => now,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const SizedBox(),
          routes: [
            eventsRoute([guestsFestivalPart, decorationsFestivalPart]),
            guestsRoute,
            buildRoute(const []),
          ],
        ),
      ],
      overrides: [
        timeZoneProvider.overrideWithValue(utcZone),
        eventCalendarProvider.overrideWith(
          (_) => calendar?.call() ?? testCalendar,
        ),
        guestCatalogProvider.overrideWith((_) => testCatalog),
        guestSheetProvider.overrideWith((_) => sprites.guests),
        decorationCatalogProvider.overrideWith((_) => readCatalog()),
        innSpritesProvider.overrideWith((_) => sprites),
      ],
    );
    await container.read(innRepositoryProvider).create(newInn());
    await container
        .read(guestBookRepositoryProvider)
        .change((book) => book.welcome('flurry', LocalDate(2026, 12, 20)));
    await pumpApp(
      tester,
      container,
      location: '/festivals',
      textScale: textScale,
      size: size,
    );
    await settle(tester);
    return container;
  }

  testWidgets('shows the festival, its guests and decorations', (tester) async {
    await open(tester);
    expect(find.text('Long Night Fair'), findsOneWidget);
    expect(find.text('Until 6 Jan'), findsOneWidget);
    expect(find.text('Festival guests 1/3'), findsOneWidget);
    expect(find.text('Flurry'), findsOneWidget);
    // Whoever has not come yet stays a secret.
    expect(find.text('Tinsel Tom'), findsNothing);
    expect(find.text('Bauble Pine'), findsOneWidget);
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/festival.png'),
    );
  });

  testWidgets('says what comes next when nothing is on', (tester) async {
    now = DateTime.utc(2027, 2, 7, 12);
    await open(tester);
    expect(find.text('A quiet time'), findsOneWidget);
    expect(find.text('Festival guests 0/3'), findsNothing);
    expect(find.text('Tomorrow'), findsOneWidget);
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/quiet.png'),
    );
  });

  testWidgets('a festival starts when the app comes back the next day', (
    tester,
  ) async {
    now = DateTime.utc(2027, 2, 7, 23);
    await open(tester);
    expect(find.text('Until 16 Feb'), findsNothing);
    [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    now = now.add(const Duration(hours: 9));
    [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await settle(tester);
    expect(find.text('Until 16 Feb'), findsOneWidget);
  });

  testWidgets('leads to the shop, and a new piece into the room', (
    tester,
  ) async {
    final container = await open(tester);
    await container
        .read(walletRepositoryProvider)
        .pay(CoinEntry(id: 'n', amount: 60, reason: CoinReason.night, at: now));
    Future<void> tap(String text) async {
      await tester.ensureVisible(find.text(text).last);
      await tester.pump();
      await tester.tap(find.text(text).last);
      await settle(tester);
    }

    await tap('Decoration shop');
    await tap('Snow Guest');
    await tap('Buy for 45 coins');
    expect(find.text('Decorate'), findsOneWidget);
    expect(find.text('Snow Guest'), findsOneWidget);
  });

  testWidgets('a guest leads to their page', (tester) async {
    await open(tester);
    await tester.tap(find.text('Flurry'));
    await settle(tester);
    expect(find.textContaining('Flurry leaves a cold spot'), findsOneWidget);
  });

  testWidgets('offers to try again if the calendar cannot be read', (
    tester,
  ) async {
    final onError = FlutterError.onError;
    FlutterError.onError = (_) {};
    var isBroken = true;
    await open(
      tester,
      calendar: () => isBroken ? throw StateError('broken') : testCalendar,
    );
    FlutterError.onError = onError;
    isBroken = false;
    await tester.tap(find.text('Try again'));
    await settle(tester);
    expect(find.text('Long Night Fair'), findsOneWidget);
  });

  testWidgets('fits a small phone with large text', (tester) async {
    await open(tester, textScale: 2, size: const Size(320, 568));
    for (var i = 0; i < 8; i++) {
      await tester.drag(find.byType(ListView), const Offset(0, -400));
      await tester.pump();
      expect(tester.takeException(), isNull);
    }
  });
}
