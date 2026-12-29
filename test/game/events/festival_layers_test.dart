import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flame/components.dart' show Vector2;
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/home_widget/inn_picture.dart';
import 'package:night_inn/game/events/festival_look.dart';
import 'package:night_inn/game/inn/day_phase.dart';
import 'package:night_inn/game/inn/inn_game.dart';
import 'package:night_inn/game/inn/inn_layout.dart';
import 'package:night_inn/game/inn/inn_scene_state.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';

import '../inn/support.dart';

void main() {
  late InnSprites sprites;
  setUpAll(() async => sprites = await loadSprites());
  tearDownAll(() => sprites.dispose());

  final festivals = [
    for (final event
        in (jsonDecode(
              File('assets/content/events/events.json').readAsStringSync(),
            ) as Map<String, Object?>)['events']!
            as List<Object?>)
      (event! as Map<String, Object?>)['id']! as String,
  ];

  Future<Image> paint(
    WidgetTester tester,
    String? eventId, {
    DayPhase phase = DayPhase.night,
    Inn? inn,
  }) async => (await tester.runAsync(
    () => paintInn(
      sprites,
      InnSceneState(inn: inn ?? fullInn, eventId: eventId),
      phase,
    ),
  ))!;

  Future<List<int>> bytesOf(WidgetTester tester, Image image) async {
    final data = await tester.runAsync(image.toByteData);
    image.dispose();
    return data!.buffer.asUint8List();
  }

  for (final id in festivals) {
    testWidgets('dresses the inn up for $id', (tester) async {
      for (final phase in [DayPhase.night, DayPhase.day]) {
        final image = await paint(tester, id, phase: phase);
        addTearDown(image.dispose);
        await expectLater(
          image,
          matchesGoldenFile('goldens/${id}_${phase.name}.png'),
        );
      }
    });
  }

  test('every festival has art and something in the air', () {
    expect(FestiveAir.of.keys, unorderedEquals(festivals));
    for (final MapEntry(key: id, value: air) in FestiveAir.of.entries) {
      expect(sprites.festivals.sprites.keys, {
        ...sprites.festivals.sprites.keys,
        for (final part in [
          'garland',
          'garland_lights',
          'yard_left',
          'yard_right',
          if (air is Drift) 'drift',
        ])
          '${id}_$part',
      });
    }
  });

  testWidgets('a festival from a newer version changes nothing', (
    tester,
  ) async {
    final plain = await bytesOf(tester, await paint(tester, null));
    final unknown = await bytesOf(tester, await paint(tester, 'robot_day'));
    expect(unknown, plain);
  });

  testWidgets('wrecked, locked and open-air rooms get no garland', (
    tester,
  ) async {
    Future<int> changes(Inn inn, AreaId area) async {
      final plain = await bytesOf(tester, await paint(tester, null, inn: inn));
      final image = await paint(tester, 'secret_admirers', inn: inn);
      final width = image.width;
      final festive = await bytesOf(tester, image);
      final room = InnLayout.rectOf(area)
          .shift(-InnLayout.boundsOf(inn).topLeft);
      var count = 0;
      // Below the ceiling, left of any window onto the sky.
      for (var y = room.top.toInt() + 4; y < room.top + 18; y++) {
        for (var x = room.left.toInt(); x < room.left + 160; x++) {
          final at = (y * width + x) * 4;
          if (plain[at] != festive[at] || plain[at + 1] != festive[at + 1]) {
            count++;
          }
        }
      }
      return count;
    }

    expect(await changes(fullInn, AreaId.lobby), greaterThan(100));
    expect(await changes(innWith({AreaId.lobby: 100}), AreaId.lobby), 0);
    expect(await changes(innWith({}), AreaId.kitchen), 0);
  });

  testWidgets('moves with the scene for hours without a mistake', (
    tester,
  ) async {
    for (final id in festivals) {
      final game = InnGame(
        sprites: sprites,
        state: InnSceneState(inn: fullInn, eventId: id),
        phase: DayPhase.night,
      )..onGameResize(Vector2(600, 500));
      // A widget would call this, and nothing public does the same.
      // ignore: invalid_use_of_internal_member
      await tester.runAsync<void>(() async => await game.load());
      game
        ..mount()
        ..update(0);
      for (var i = 0; i < 10; i++) {
        for (var skip = 0; skip < 997; skip++) {
          game.tick();
        }
        final recorder = PictureRecorder();
        game.render(Canvas(recorder));
        recorder.endRecording().dispose();
      }
      game.onRemove();
    }
  });
}
