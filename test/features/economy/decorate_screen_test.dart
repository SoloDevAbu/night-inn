import 'dart:ui' show GestureSettings;

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/economy/economy_strings.dart';
import 'package:night_inn/features/economy/room_picture.dart';
import 'package:night_inn/features/economy/shop_screen.dart';
import 'package:night_inn/features/events/events.dart';
import 'package:night_inn/features/feedback/feedback.dart';
import 'package:night_inn/features/inn/inn.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';

import '../../data/telemetry/fake_telemetry_service.dart';
import '../../game/inn/support.dart';
import '../../support/app_harness.dart';
import '../events/support.dart';
import 'support.dart';

void main() {
  late InnSprites sprites;
  setUpAll(() async => sprites = await loadSprites());
  tearDownAll(() => sprites.dispose());

  const tank = OwnedDecoration(id: 'tank', decorationId: 'fish_tank');
  const portrait = OwnedDecoration(
    id: 'portrait',
    decorationId: 'ghost_portrait',
    placement: Placement(area: AreaId.lobby, x: 4, y: 1),
  );

  Future<ProviderContainer> open(
    WidgetTester tester, {
    int coins = 0,
    Inn Function(Inn inn)? inn,
    List<OwnedDecoration> owned = const [],
    String location = '/build/decorate/lobby',
    EventCalendar? calendar,
  }) async {
    final container = await startEconomy(
      sprites,
      coins: coins,
      inn: inn,
      calendar: calendar,
    );
    for (final piece in owned) {
      await container.read(decorationRepositoryProvider).save(piece);
    }
    await pumpApp(tester, container, location: location);
    await settle(tester);
    return container;
  }

  Future<void> tap(WidgetTester tester, String text) async {
    final target = find.text(text);
    await tester.ensureVisible(target);
    await tester.pump();
    await tester.tap(target);
    await settle(tester);
  }

  List<OwnedDecoration> saved(ProviderContainer container) =>
      container.read(innDecorationsProvider).requireValue;

  RoomPicture picture(WidgetTester tester) =>
      tester.widget(find.byType(RoomPicture));

  /// The middle of a tile on the screen. The room is 320 wide here.
  Offset tileAt(WidgetTester tester, int x, int y) {
    final box = find.descendant(
      of: find.byType(RoomPicture),
      matching: find.byType(CustomPaint),
    );
    final room = tester.getRect(box);
    return room.topLeft +
        Offset((x + 0.5) * room.width / 10, (y + 0.5) * room.height / 6);
  }

  testWidgets('puts a stored piece where the arrows move it', (tester) async {
    final container = await open(tester, owned: [tank, portrait]);
    await tap(tester, 'Bonefish Tank');
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/placing.png'),
    );
    expect(picture(tester).marker!.placement.x, 0);
    await tester.tap(find.bySemanticsLabel('Move right'));
    await tester.tap(find.bySemanticsLabel('Move right'));
    await tester.pump();
    // Nothing is saved yet.
    expect(saved(container), contains(tank));

    await tap(tester, 'Put it here');
    const spot = Placement(area: AreaId.lobby, x: 2, y: 4);
    expect(saved(container), contains(tank.placeAt(spot)));
    expect(find.text('In storage'), findsNothing);
    expect(
      find.bySemanticsLabel(
        'Lobby, level 1. Decorations: Ghost Portrait, Bonefish Tank.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a finger can drag a piece, also up and down', (tester) async {
    final container = await open(tester, owned: [portrait]);
    final list = tester.state<ScrollableState>(find.byType(Scrollable).first);
    await tester.dragFrom(
      tileAt(tester, 5, 2),
      tileAt(tester, 2, 1) - tileAt(tester, 5, 2),
    );
    await tester.pump();
    expect(
      picture(tester).marker!.placement,
      const Placement(area: AreaId.lobby, x: 1, y: 0),
    );
    await tester.dragFrom(
      tileAt(tester, 1, 0),
      tileAt(tester, 1, 2) - tileAt(tester, 1, 0),
    );
    await tester.pump();
    expect(list.position.pixels, 0);
    await tap(tester, 'Put it here');
    expect(
      saved(container).single.placement,
      const Placement(area: AreaId.lobby, x: 1, y: 2),
    );
  });

  testWidgets('a slow drag moves the piece on phones that scroll early', (
    tester,
  ) async {
    await open(tester, owned: [portrait]);
    addTearDown(tester.view.resetGestureSettings);
    final list = tester.state<ScrollableState>(find.byType(Scrollable).first);
    // In physical pixels.
    final ratio = tester.view.devicePixelRatio;
    for (final slop in [8.0, 6.0, 4.0]) {
      tester.view.gestureSettings = GestureSettings(
        physicalTouchSlop: slop * ratio,
      );
      await tester.pump();
      final finger = await tester.startGesture(tileAt(tester, 5, 2));
      for (var i = 0; i < 40; i++) {
        await finger.moveBy(const Offset(0, -1));
      }
      await finger.up();
      await tester.pump();
      expect(list.position.pixels, 0, reason: 'slop $slop');
      expect(picture(tester).marker!.placement.y, 0, reason: 'slop $slop');
      // Back to where it started, for the next one.
      await tap(tester, 'Cancel');
    }
  });

  testWidgets('a screen reader hears where each arrow moves the piece', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await open(tester, owned: [tank]);
    await tap(tester, 'Bonefish Tank');
    // Android announces a live region only when its label changes.
    void hears(String label) => expect(
      tester.getSemantics(find.bySemanticsLabel(label)),
      isSemantics(label: label, isLiveRegion: true),
    );
    hears('${EconomyStrings.spot(1, 5)} ${EconomyStrings.placeHint}');
    await tester.tap(find.bySemanticsLabel('Move right'));
    await tester.pump();
    hears('${EconomyStrings.spot(2, 5)} ${EconomyStrings.placeHint}');
    handle.dispose();
  });

  testWidgets('refuses the stairs and taken tiles', (tester) async {
    await open(
      tester,
      owned: [
        tank,
        const OwnedDecoration(
          id: 'fern',
          decorationId: 'potted_fern',
          placement: Placement(area: AreaId.lobby, x: 0, y: 4),
        ),
      ],
    );
    PixelButton put() =>
        tester.widget(find.widgetWithText(PixelButton, 'Put it here'));

    await tap(tester, 'Bonefish Tank');
    // Starts beside the fern.
    expect(picture(tester).marker!.placement.x, 1);
    expect(put().onPressed, isNotNull);
    await tester.tap(find.bySemanticsLabel('Move left'));
    await tester.pump();
    expect(find.text('Something is in the way here.'), findsOneWidget);
    expect(put().onPressed, isNull);
    // In front of the stairs.
    await tester.tapAt(tileAt(tester, 9, 5));
    await tester.pump();
    expect(picture(tester).marker!.placement.x, 8);
    expect(put().onPressed, isNull);
  });

  testWidgets('going back puts the piece where it was', (tester) async {
    final container = await open(tester, owned: [portrait]);
    await tester.tapAt(tileAt(tester, 4, 1));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Move down'));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel('Back'));
    await settle(tester);
    expect(find.text('Decorate'), findsOneWidget);
    expect(picture(tester).marker, isNull);
    expect(picture(tester).decorations, [portrait]);
    expect(saved(container), [portrait]);

    await tester.tap(find.bySemanticsLabel('Back'));
    await settle(tester);
    expect(find.text('Decorate'), findsNothing);
  });

  testWidgets('puts a piece back in storage', (tester) async {
    final container = await open(tester, owned: [portrait]);
    await tap(tester, 'Ghost Portrait');
    await tap(tester, 'Put in storage');
    expect(saved(container), [portrait.store()]);
    expect(find.text('In storage'), findsOneWidget);
  });

  testWidgets('a piece only goes to rooms it is made for', (tester) async {
    const gnome = OwnedDecoration(id: 'gnome', decorationId: 'garden_gnome');
    final container = await open(
      tester,
      owned: [gnome],
      inn: (inn) => inn.unlock(AreaId.kitchen).unlock(AreaId.garden),
    );
    await tester.tap(find.bySemanticsLabel('Next room'));
    await tester.pump();
    expect(picture(tester).area, AreaId.bedrooms);
    await tap(tester, 'Garden Gnome');
    expect(picture(tester).area, AreaId.garden);
    for (final label in ['Next room', 'Previous room']) {
      expect(
        tester
            .widget<PixelButton>(
              find.byWidgetPredicate(
                (widget) =>
                    widget is PixelButton && widget.semanticLabel == label,
              ),
            )
            .onPressed,
        isNull,
      );
    }
    await tap(tester, 'Put it here');
    expect(saved(container).single.placement!.area, AreaId.garden);
  });

  testWidgets('a closed room opens the lobby instead', (tester) async {
    await open(tester, location: '/build/decorate/tower');
    expect(picture(tester).area, AreaId.lobby);
    await open(tester, location: '/build/decorate/attic');
    expect(picture(tester).area, AreaId.lobby);
  });

  testWidgets('ignores a piece from a newer version of the app', (
    tester,
  ) async {
    await open(
      tester,
      owned: [
        const OwnedDecoration(
          id: 'new',
          decorationId: 'from_the_future',
          placement: Placement(area: AreaId.lobby, x: 0, y: 0),
        ),
      ],
    );
    expect(tester.takeException(), isNull);
    expect(find.text('In this room'), findsNothing);
  });

  testWidgets('buys a piece and starts placing it', (tester) async {
    final container = await open(tester, coins: 100);
    await tap(tester, 'Decoration shop');
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/shop.png'),
    );
    await tap(tester, 'Potted Fern');
    await tap(tester, 'Buy for 25 coins');
    expect(find.text('Decorate'), findsOneWidget);
    expect(picture(tester).marker, isNotNull);
    expect(container.read(walletProvider).requireValue.coins, 75);
    expect(heardIn(container), [GameCue.place.asset]);
    // Paid for, so it is kept even if the app closes now.
    expect(saved(container).single.decorationId, 'potted_fern');
    await tap(tester, 'Put it here');
    expect(saved(container).single.placement, isNotNull);
  });

  testWidgets('the shop first shows what the festival brings', (tester) async {
    // It is 28 December.
    final container = await open(
      tester,
      coins: 100,
      location: '/build/decorate/lobby/shop',
      calendar: testCalendar,
    );
    expect(find.text('Long Night Fair, until 6 Jan'), findsOneWidget);
    expect(find.text('Snow Guest'), findsOneWidget);
    expect(find.text('Heart Pouffe', skipOffstage: false), findsNothing);
    await tap(tester, 'Snow Guest');
    await tap(tester, 'Buy for 45 coins');
    expect(saved(container).single.decorationId, 'snow_guest');
  });

  testWidgets('pieces out of season stay usable but are not sold', (
    tester,
  ) async {
    await open(
      tester,
      owned: [const OwnedDecoration(id: 'heart', decorationId: 'heart_pouffe')],
      calendar: testCalendar,
    );
    expect(find.text('Heart Pouffe'), findsOneWidget);
    await tap(tester, 'Heart Pouffe');
    await tap(tester, 'Put it here');
    await tap(tester, 'Decoration shop');
    expect(find.text('Snow Guest'), findsOneWidget);
    final shop = find.byType(ShopScreen);
    expect(
      find.descendant(of: shop, matching: find.text('Heart Pouffe')),
      findsNothing,
    );
  });

  testWidgets('the shop says what is missing', (tester) async {
    final container = await open(
      tester,
      coins: 20,
      owned: [tank],
      location: '/build/decorate/lobby/shop',
    );
    await tap(tester, 'Potted Fern');
    expect(find.text('You need 5 coins more.'), findsOneWidget);
    await tap(tester, 'Not now');

    final list = find.byType(Scrollable).first;
    await tester.scrollUntilVisible(
      find.text('You have 1'),
      200,
      scrollable: list,
    );
    // The garden is still closed.
    await tester.scrollUntilVisible(
      find.text('Garden Gnome'),
      200,
      scrollable: list,
    );
    await tap(tester, 'Garden Gnome');
    expect(find.text('Open the garden first.'), findsOneWidget);
    expect(find.textContaining('Buy for'), findsNothing);
    await tap(tester, 'Not now');
    expect(container.read(walletProvider).requireValue.coins, 20);
  });

  testWidgets('the shop does not sell what comes in a pack', (tester) async {
    await open(tester, coins: 1000, location: '/build/decorate/lobby/shop');
    tester.view.physicalSize = const Size(720, 9000);
    await settle(tester);
    expect(find.text('Potted Fern'), findsOneWidget);
    expect(find.text('Moonflower'), findsNothing);
  });

  testWidgets('the shop keeps the basement secret', (tester) async {
    Future<Set<String>> texts({required bool isOpen}) async {
      await open(
        tester,
        coins: 1000,
        inn: isOpen ? (inn) => inn.unlock(AreaId.basement) : null,
        location: '/build/decorate/lobby/shop',
      );
      tester.view.physicalSize = const Size(720, 9000);
      await settle(tester);
      return {
        for (final text in tester.widgetList<PixelText>(find.byType(PixelText)))
          text.text,
      };
    }

    expect(await texts(isOpen: true), contains('Cellar Crystals'));
    expect(await texts(isOpen: false), isNot(contains('Cellar Crystals')));
    await tap(tester, 'Coffin Bed');
    expect(find.text('Open the tower first.'), findsOneWidget);
  });

  testWidgets('counts what was built, and nothing else about it', (
    tester,
  ) async {
    final analytics = FakeTelemetryService<AnalyticsEvent>();
    final container = await startEconomy(
      sprites,
      coins: 200,
      inn: (inn) => inn.hurt(AreaId.lobby, 10),
      analytics: analytics,
    );
    await container.read(decorationRepositoryProvider).save(tank);
    await pumpApp(
      tester,
      container,
      location: '/build',
      size: const Size(360, 3400),
    );
    await settle(tester);
    await tap(tester, 'Repair for 10 coins');
    await tap(tester, 'Open for 150 coins');
    await tester.tap(find.text('Open for 150 coins').last);
    await settle(tester);
    await tap(tester, 'Lovely');
    await tap(tester, 'Decorate the kitchen');
    await tap(tester, 'Bonefish Tank');
    await tap(tester, 'Put it here');
    await tap(tester, 'Bonefish Tank');
    await tap(tester, 'Put in storage');
    expect(analytics.sent, [
      const AnalyticsEvent.appOpened(),
      const AnalyticsEvent.damageRepaired(),
      AnalyticsEvent.areaOpened(AreaId.kitchen),
      const AnalyticsEvent.decorationPlaced(),
    ]);
    // The clock stands still here, and at one moment the most special wins.
    expect(heardIn(container), [GameCue.repair.asset, GameCue.area.asset]);
    await tester.pump(const Duration(seconds: 5));
  });
}
