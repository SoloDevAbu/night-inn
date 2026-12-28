import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/game/inn/day_phase.dart';
import 'package:night_inn/game/inn/inn_game.dart';
import 'package:night_inn/game/inn/inn_layout.dart';
import 'package:night_inn/game/inn/inn_scene_state.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';
import 'package:night_inn/game/inn/inn_view.dart';

import 'support.dart';

void main() {
  late InnSprites sprites;
  setUpAll(() async => sprites = await loadSprites());
  tearDownAll(() => sprites.dispose());

  Future<void> show(
    WidgetTester tester,
    InnSceneState state, {
    DayPhase phase = DayPhase.day,
    bool lessMotion = false,
    bool onScreen = true,
    Size size = const Size(360, 640),
  }) async {
    tester.view
      ..devicePixelRatio = 2
      ..physicalSize = size * 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: MediaQueryData(
            size: size,
            devicePixelRatio: 2,
            disableAnimations: lessMotion,
          ),
          child: TickerMode(
            enabled: onScreen,
            child: InnView(
              sprites: sprites,
              state: state,
              phase: phase,
              semanticLabel: 'The inn',
            ),
          ),
        ),
      ),
    );
    await tester.pump();
  }

  InnGame gameOf(WidgetTester tester) =>
      tester.widget<GameWidget>(find.byType(GameWidget<InnGame>)).game!
          as InnGame;

  Offset cameraOf(WidgetTester tester) =>
      gameOf(tester).camera.visibleWorldRect.center;

  /// Three real guests, whoever the art has.
  InnSceneState withGuests(Inn inn, {List<OwnedDecoration> decor = const []}) =>
      InnSceneState(
        inn: inn,
        decorations: decor,
        guestIds: ({
          for (final name in sprites.guests.sprites.keys)
            name.substring(0, name.lastIndexOf('_')),
        }.toList()..sort()).take(6),
      );

  List<OwnedDecoration> someDecor() {
    final names = sprites.furniture.sprites.keys.toList()..sort();
    return [
      for (final (index, name) in names.take(3).indexed)
        OwnedDecoration(
          id: name,
          decorationId: name,
          placement: Placement(
            area: AreaId.lobby,
            x: index * 3,
            y: 6 - sprites.furniture[name].height ~/ InnLayout.tile,
          ),
        ),
      const OwnedDecoration(id: 'stored', decorationId: 'stored'),
      const OwnedDecoration(
        id: 'unknown',
        decorationId: 'from_the_future',
        placement: Placement(area: AreaId.lobby, x: 0, y: 0),
      ),
    ];
  }

  Future<void> matches(String name) =>
      expectLater(find.byType(InnView), matchesGoldenFile('goldens/$name.png'));

  testWidgets('looks right on the first evening', (tester) async {
    await show(tester, sceneOf(innWith({})), phase: DayPhase.dusk);
    await matches('first_evening');
  });

  for (final phase in DayPhase.values) {
    testWidgets('looks right with everything open, ${phase.name}', (
      tester,
    ) async {
      await show(
        tester,
        withGuests(fullInn, decor: someDecor()),
        phase: phase,
        size: const Size(640, 420),
      );
      await matches('open_${phase.name}');
    });
  }

  testWidgets('shows damage, and a wrecked room is dark', (tester) async {
    final inn = innWith({
      AreaId.lobby: 10,
      AreaId.bedrooms: 40,
      AreaId.kitchen: 80,
    });
    await show(
      tester,
      withGuests(inn),
      phase: DayPhase.night,
      size: const Size(640, 420),
    );
    await matches('damaged');

    final game = gameOf(tester);
    bool isLit(AreaId area) => game.isLampLit(inn.areas[area]!);
    expect(isLit(AreaId.lobby), isTrue);
    expect(isLit(AreaId.kitchen), isFalse);
    var litTicks = 0;
    for (var i = 0; i < 60; i++) {
      game.tick();
      if (isLit(AreaId.bedrooms)) litTicks++;
    }
    expect(litTicks, 55);
  });

  testWidgets('every level of every area can be drawn', (tester) async {
    for (var level = 1; level <= Area.maxLevel; level++) {
      for (final damage in [0, 10, 40, 80]) {
        await show(
          tester,
          sceneOf(
            innWith({
              for (final area in AreaId.values) area: damage,
            }, level: level),
          ),
          phase: DayPhase.night,
        );
        expect(tester.takeException(), isNull);
      }
    }
  });

  testWidgets('moves while visible, and not while hidden', (tester) async {
    await show(tester, sceneOf(innWith({})));
    final game = gameOf(tester);
    await tester.pump(const Duration(seconds: 1));
    final moved = game.elapsed;
    expect(moved, greaterThan(const Duration(milliseconds: 500)));

    // Another screen covers it.
    await show(tester, sceneOf(innWith({})), onScreen: false);
    final covered = game.elapsed;
    await tester.pump(const Duration(seconds: 5));
    expect(game.elapsed, covered);

    await show(tester, sceneOf(innWith({})));
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.paused);
    final hidden = game.elapsed;
    await tester.pump(const Duration(seconds: 5));
    expect(game.elapsed, hidden);

    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden)
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 1));
    expect(game.elapsed, greaterThan(hidden));
    expect(game.paused, isTrue, reason: 'only ticks may move the engine');
  });

  testWidgets('with less motion it stands still but still shows changes', (
    tester,
  ) async {
    await show(tester, sceneOf(innWith({})), lessMotion: true);
    final game = gameOf(tester);
    expect(game.world.children, isNotEmpty);
    await tester.pump(const Duration(seconds: 5));
    expect(game.elapsed, Duration.zero);

    final wrecked = sceneOf(innWith({AreaId.lobby: 80}));
    await show(tester, wrecked, lessMotion: true);
    expect(gameOf(tester), same(game));
    expect(game.state, wrecked);

    // No flight there either.
    await tester.tapAt(const Offset(180, 200));
    await tester.pump();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a drag looks around and a swipe glides on', (tester) async {
    await show(tester, sceneOf(fullInn));
    final start = cameraOf(tester);
    await tester.drag(find.byType(InnView), const Offset(-200, 0));
    await tester.pump();
    final dragged = cameraOf(tester);
    expect(dragged.dx, greaterThan(start.dx + 50));

    await tester.fling(find.byType(InnView), const Offset(-60, 0), 1500);
    await tester.pump();
    final released = cameraOf(tester);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pump(const Duration(seconds: 1));
    expect(cameraOf(tester).dx, greaterThan(released.dx));
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('a pinch zooms', (tester) async {
    await show(tester, sceneOf(fullInn));
    final before = gameOf(tester).camera.viewfinder.zoom;
    final a = await tester.startGesture(const Offset(100, 300), pointer: 1);
    final b = await tester.startGesture(const Offset(260, 300), pointer: 2);
    await a.moveBy(const Offset(50, 0));
    await b.moveBy(const Offset(-50, 0));
    await tester.pump();
    expect(gameOf(tester).camera.viewfinder.zoom, lessThan(before));
    await a.up();
    await b.up();
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('a tap shows a room up close, and another one goes back', (
    tester,
  ) async {
    await show(tester, sceneOf(fullInn), size: const Size(640, 420));
    final home = cameraOf(tester);
    final zoom = gameOf(tester).camera.viewfinder.zoom;
    Offset screen(AreaId area) {
      final view = gameOf(tester).camera.visibleWorldRect;
      return (InnLayout.rectOf(area).center - view.topLeft) *
          gameOf(tester).camera.viewfinder.zoom;
    }

    await tester.tapAt(screen(AreaId.bedrooms));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(gameOf(tester).camera.viewfinder.zoom, greaterThan(zoom));
    expect(
      (cameraOf(tester) - InnLayout.rectOf(AreaId.bedrooms).center).distance,
      lessThan(2),
    );

    await tester.tapAt(screen(AreaId.bedrooms));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(cameraOf(tester), home);
    expect(gameOf(tester).camera.viewfinder.zoom, zoom);
  });

  testWidgets('every art pixel covers whole device pixels', (tester) async {
    await show(tester, sceneOf(fullInn));
    await tester.drag(find.byType(InnView), const Offset(-33.3, 21.7));
    await tester.pump();
    final finder = gameOf(tester).camera.viewfinder;
    final scale = finder.zoom * 2;
    expect(scale, moreOrLessEquals(scale.roundToDouble()));
    for (final corner in [finder.position.x, finder.position.y]) {
      final pixel = corner * scale;
      expect(pixel, moreOrLessEquals(pixel.roundToDouble(), epsilon: 0.01));
    }
  });

  testWidgets('has a description for screen readers', (tester) async {
    await show(tester, sceneOf(innWith({})));
    expect(find.bySemanticsLabel('The inn'), findsOneWidget);
  });
}
