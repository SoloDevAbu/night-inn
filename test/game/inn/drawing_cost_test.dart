import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/components.dart' show Vector2;
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/game/inn/day_phase.dart';
import 'package:night_inn/game/inn/inn_game.dart';
import 'package:night_inn/game/inn/inn_scene_state.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';

import 'support.dart';

/// Adds up what the scene asks for, instead of drawing it.
class _Meter implements Canvas {
  double filled = 0;
  int atlases = 0;
  int filteredAtlases = 0;

  @override
  void drawRect(Rect rect, Paint paint) => filled += rect.width * rect.height;

  @override
  void drawRawAtlas(
    Image atlas,
    Float32List rstTransforms,
    Float32List rects,
    Int32List? colors,
    BlendMode? blendMode,
    Rect? cullRect,
    Paint paint,
  ) {
    atlases++;
    if (paint.colorFilter != null) filteredAtlases++;
  }

  @override
  void noSuchMethod(Invocation invocation) {}
}

/// The scene draws 15 times a second for as long as the home screen is open.
void main() {
  late InnSprites sprites;
  setUpAll(() async => sprites = await loadSprites());
  tearDownAll(() => sprites.dispose());

  Future<_Meter> measure(DayPhase phase) async {
    final game = InnGame(
      sprites: sprites,
      state: InnSceneState(
        inn: Inn.fresh(id: 'inn', name: 'Inn', seed: 7),
        eventId: 'long_night_fair',
      ),
      phase: phase,
    )..onGameResize(Vector2(216, 280));
    // As in inn_picture.dart: there is no widget to call this.
    // ignore: invalid_use_of_internal_member
    await game.load();
    game
      ..mount()
      ..update(0);
    game.camera.viewfinder.position = Vector2(0, -180);
    game.redraw();
    final meter = _Meter();
    for (final layer in game.world.children) {
      layer.renderTree(meter);
    }
    return meter;
  }

  test('paints the sky and the earth about once', () async {
    for (final phase in DayPhase.values) {
      final meter = await measure(phase);
      expect(meter.filled / (216 * 280), inInclusiveRange(0.9, 1.6));
    }
  });

  test('lets it snow without a second picture of the screen', () async {
    final meter = await measure(DayPhase.night);
    expect(meter.atlases, 1);
    expect(meter.filteredAtlases, 0);
  });
}
