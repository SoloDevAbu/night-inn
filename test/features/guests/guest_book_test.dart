import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/features/events/events.dart';
import 'package:night_inn/features/guests/guests.dart';
import 'package:night_inn/features/home/home.dart';

import '../../support/app_harness.dart';
import '../events/support.dart';
import 'support.dart';

void main() {
  final routes = [
    GoRoute(
      path: '/',
      builder: (_, _) => const SizedBox(),
      routes: [guestsRoute],
    ),
  ];

  /// Decoding the picture needs real time, and the rest needs pumped time.
  Future<void> waitForPages(WidgetTester tester) async {
    for (var i = 0; i < 100; i++) {
      await tester.pump();
      if (find.text('Finding the right page...').evaluate().isEmpty) {
        // The page has only now asked whether the guest's area is open.
        await tester.pump();
        await tester.pump();
        return;
      }
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
    }
    fail('The guest book did not load');
  }

  Future<ProviderContainer> open(
    WidgetTester tester, {
    String location = '/guests',
    List<String> met = const [],
    Set<AreaId> areas = const {},
    TestGuestAssets? assets,
    List<Override> overrides = const [],
    Size size = const Size(360, 780),
    double textScale = 1,
  }) async {
    final bundle = assets ?? (await tester.runAsync(testGuestAssets))!;
    final container = await createTestContainer(
      routes: routes,
      overrides: [
        guestAssetsProvider.overrideWithValue(bundle),
        eventCalendarProvider.overrideWith((_) => testCalendar),
        ...overrides,
      ],
    );
    await container
        .read(innRepositoryProvider)
        .change((inn) => areas.fold(inn, (inn, area) => inn.unlock(area)));
    await container
        .read(guestBookRepositoryProvider)
        .change(
          (book) => met.fold(
            book,
            (book, id) => book
                .welcome(id, LocalDate(2026, 12, 3))
                .welcome(id, LocalDate(2026, 12, 28)),
          ),
        );
    await pumpApp(
      tester,
      container,
      location: location,
      size: size,
      textScale: textScale,
    );
    await waitForPages(tester);
    return container;
  }

  Finder scrollable() => find.byType(Scrollable).last;

  testWidgets('a new book has only outlines', (tester) async {
    await open(tester);

    expect(find.text('0 of 82 guests met'), findsOneWidget);
    expect(find.textContaining('your first guest'), findsOneWidget);
    expect(find.text('Barnaby Sheet'), findsNothing);
    expect(find.bySemanticsLabel('Guest not met yet, Common'), findsAtLeast(3));
  });

  testWidgets('shows who has been met', (tester) async {
    await open(tester, met: ['barnaby_sheet', 'count_snoozula', 'elspeth']);

    expect(find.text('3 of 82 guests met'), findsOneWidget);
    expect(find.text('2/24'), findsOneWidget);
    expect(find.text('Barnaby Sheet'), findsOneWidget);
    expect(find.text('Mothilda'), findsNothing);
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/guest_book.png'),
    );

    await tester.scrollUntilVisible(
      find.text('Elspeth, the First Innkeeper'),
      400,
      scrollable: scrollable(),
    );
    expect(find.text('Legendary'), findsOneWidget);
  });

  testWidgets('a guest from a newer version is not counted', (tester) async {
    await open(tester, met: ['wick', 'guest_from_the_future']);
    expect(find.text('1 of 82 guests met'), findsOneWidget);
  });

  testWidgets('a guest who arrives shows up at once', (tester) async {
    final container = await open(tester);
    await container
        .read(guestBookRepositoryProvider)
        .change((book) => book.welcome('mothilda', LocalDate(2026, 12, 28)));
    await tester.pump();
    await tester.pump();

    expect(find.text('Mothilda'), findsOneWidget);
    expect(find.text('1 of 82 guests met'), findsOneWidget);
  });

  testWidgets('a tile opens the page with the story', (tester) async {
    await open(tester, met: ['wick']);
    await tester.ensureVisible(find.text('Wick'));
    await tester.tap(find.text('Wick'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));

    expect(find.textContaining('He sleeps with himself on.'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^A stubby candle')), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('3 Dec 2026'), findsOneWidget);
    expect(find.text('28 Dec 2026'), findsOneWidget);
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/guest.png'),
    );

    await tester.tap(find.bySemanticsLabel('Back'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Wick'), findsOneWidget);
    expect(find.textContaining('He sleeps'), findsNothing);
  });

  testWidgets('keeps a guest who has not come yet a secret', (tester) async {
    final semantics = tester.ensureSemantics();
    await open(tester, location: '/guests/old_lull');

    expect(find.text('Not met yet'), findsOneWidget);
    expect(find.text('Waiting for your inn to open a tower.'), findsOneWidget);
    expect(find.textContaining('Lull'), findsNothing);
    expect(find.bySemanticsLabel(RegExp('whale')), findsNothing);
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/guest_not_met.png'),
    );
    semantics.dispose();
  });

  testWidgets('once their area is open, says how to meet a guest', (
    tester,
  ) async {
    await open(tester, location: '/guests/old_lull', areas: {AreaId.tower});
    expect(find.textContaining('The longer your streak'), findsOneWidget);
  });

  testWidgets('says when a festival guest comes', (tester) async {
    await open(tester, location: '/guests/rosalind_thorn');
    expect(
      find.text(
        'Only comes for Secret Admirers, 8 Feb to 16 Feb. Sleep on time '
        'then and they may turn up.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Rosalind'), findsNothing);
  });

  testWidgets('still gives advice when the inn cannot be read', (tester) async {
    await open(
      tester,
      location: '/guests/old_lull',
      overrides: [
        innProvider.overrideWithValue(
          AsyncError(StateError('unreadable'), StackTrace.empty),
        ),
      ],
    );
    // Reported, not swallowed.
    expect(tester.takeException(), isStateError);
    expect(find.textContaining('The longer your streak'), findsOneWidget);
  });

  testWidgets('does not give the secret basement away', (tester) async {
    await open(tester, location: '/guests/boiler_bert');
    expect(find.textContaining('basement'), findsNothing);
    expect(find.textContaining('you have not found'), findsOneWidget);
  });

  testWidgets('an unknown guest has no page', (tester) async {
    await open(tester, location: '/guests/nobody');
    expect(find.textContaining('Nobody by that name'), findsOneWidget);
  });

  testWidgets('says so when the pictures cannot be loaded, and tries again', (
    tester,
  ) async {
    final good = (await tester.runAsync(testGuestAssets))!;
    final assets = TestGuestAssets({...good.files})
      ..files.remove('assets/sprites/guests.png');
    await open(tester, assets: assets);
    expect(tester.takeException(), isStateError);
    expect(find.textContaining('stuck shut'), findsOneWidget);

    assets.files.addAll(good.files);
    await tester.tap(find.text('Try again'));
    await waitForPages(tester);
    expect(find.text('0 of 82 guests met'), findsOneWidget);
  });

  testWidgets('forgets the pictures when the book is closed', (tester) async {
    final container = await open(tester);
    final sheet = container.read(guestSheetProvider).requireValue;
    container.read(routerProvider).go('/');
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.pump();
    expect(sheet.image.debugDisposed, isTrue);
  });

  for (final location in ['/guests', '/guests/duchess_ottoline']) {
    testWidgets('$location fits a small phone with large text', (tester) async {
      await open(
        tester,
        location: location,
        met: [for (final guest in testCatalog.guests) guest.id],
        size: const Size(320, 480),
        textScale: 2,
      );
      expect(tester.takeException(), isNull);
      await tester.fling(scrollable(), const Offset(0, -3000), 5000);
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    });
  }
}
