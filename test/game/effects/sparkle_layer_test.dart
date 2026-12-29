import 'package:flame/game.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/game/effects/sparkle_layer.dart';
import 'package:night_inn/game/inn/day_phase.dart';
import 'package:night_inn/game/inn/inn_game.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';
import 'package:night_inn/game/inn/inn_view.dart';

import '../inn/support.dart';

void main() {
  final before = innWith({AreaId.lobby: 40, AreaId.bedrooms: 0});

  group('AreaChange', () {
    test('sees what became of each area', () {
      expect(AreaChange.between(before, before), isEmpty);
      expect(AreaChange.between(before, before.rename('Bat Towers')), isEmpty);
      final after = before
          .mend(AreaId.lobby, 10)
          .levelUp(AreaId.bedrooms)
          .unlock(AreaId.kitchen);
      expect(AreaChange.between(before, after), {
        AreaId.lobby: AreaChange.mended,
        AreaId.bedrooms: AreaChange.upgraded,
        AreaId.kitchen: AreaChange.opened,
      });
      expect(AreaChange.between(before, before.hurt(AreaId.lobby, 5)), {
        AreaId.lobby: AreaChange.hurt,
      });
    });
  });

  group('SparkleLayer', () {
    late InnSprites sprites;
    setUpAll(() async => sprites = await loadSprites());
    tearDownAll(() => sprites.dispose());

    Future<void> show(
      WidgetTester tester,
      Inn inn, {
      bool lessMotion = false,
      bool onScreen = true,
    }) async {
      tester.view
        ..devicePixelRatio = 2
        ..physicalSize = const Size(720, 1280);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: MediaQueryData(
              size: const Size(360, 640),
              devicePixelRatio: 2,
              disableAnimations: lessMotion,
            ),
            child: TickerMode(
              enabled: onScreen,
              child: InnView(
                sprites: sprites,
                state: sceneOf(inn),
                phase: DayPhase.day,
                semanticLabel: 'The inn',
              ),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    Map<AreaId, AreaChange> bursts(WidgetTester tester) {
      final game =
          tester.widget<GameWidget>(find.byType(GameWidget<InnGame>)).game!
              as InnGame;
      return game.world.children.whereType<SparkleLayer>().single.bursts;
    }

    testWidgets('sparkles over what got better, for a moment', (tester) async {
      await show(tester, before);
      await tester.pump(InnGame.tickTime);
      expect(bursts(tester), isEmpty, reason: 'nothing happened yet');

      await show(
        tester,
        before.mend(AreaId.lobby, 40).levelUp(AreaId.bedrooms),
      );
      for (var i = 0; i < 8; i++) {
        await tester.pump(InnGame.tickTime);
      }
      expect(bursts(tester), {
        AreaId.lobby: AreaChange.mended,
        AreaId.bedrooms: AreaChange.upgraded,
      });
      await expectLater(
        find.byType(InnView),
        matchesGoldenFile('goldens/sparkles.png'),
      );

      for (var i = 0; i < AreaChange.opened.ticks; i++) {
        await tester.pump(InnGame.tickTime);
      }
      expect(bursts(tester), isEmpty);
    });

    testWidgets('raises dust where something broke', (tester) async {
      await show(tester, before);
      await tester.pump(InnGame.tickTime);
      await show(tester, before.hurt(AreaId.lobby, 20));
      for (var i = 0; i < 6; i++) {
        await tester.pump(InnGame.tickTime);
      }
      expect(bursts(tester), {AreaId.lobby: AreaChange.hurt});
      await expectLater(
        find.byType(InnView),
        matchesGoldenFile('goldens/dust.png'),
      );
    });

    testWidgets('waits until the inn can be seen', (tester) async {
      await show(tester, before);
      await tester.pump(InnGame.tickTime);
      final after = before.mend(AreaId.lobby, 40);
      await show(tester, after, onScreen: false);
      await tester.pump(const Duration(minutes: 1));
      expect(bursts(tester), isEmpty);

      await show(tester, after);
      await tester.pump(InnGame.tickTime);
      expect(bursts(tester), {AreaId.lobby: AreaChange.mended});
    });

    testWidgets('does nothing with less motion, not even later', (
      tester,
    ) async {
      await show(tester, before, lessMotion: true);
      final after = before.mend(AreaId.lobby, 40);
      await show(tester, after, lessMotion: true);
      expect(bursts(tester), isEmpty);

      await show(tester, after);
      await tester.pump(InnGame.tickTime);
      expect(bursts(tester), isEmpty);
    });
  });
}
