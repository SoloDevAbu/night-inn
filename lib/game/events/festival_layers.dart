import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/core/seeded_random.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/game/events/festival_look.dart';
import 'package:night_inn/game/inn/inn_game.dart';
import 'package:night_inn/game/inn/inn_layout.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';

/// Dresses the scene up for `InnSceneState.eventId`. Draws nothing without a
/// festival, or for one that this version of the app has no art for.
///
/// Everything follows from `InnGame.elapsed`, so that it also looks right when
/// the scene stands still, as in the home screen widget.
abstract class _FestivalLayer extends Component with HasGameReference<InnGame> {
  new({required super.priority});

  void renderFestival(Canvas canvas, String id);

  PixelSpriteSheet get sheet => game.sprites.festivals;

  double get seconds => game.elapsed.inMilliseconds / 1000;

  @override
  void render(Canvas canvas) {
    final id = game.state.eventId;
    if (id == null || !sheet.sprites.containsKey('${id}_garland')) return;
    renderFestival(canvas, id);
  }
}

/// What a festival puts beside the inn and on the grass.
class YardLayer extends _FestivalLayer {
  new() : super(priority: InnLayer.yard);

  /// The middle of each piece: below the sign, and right of the garden.
  static const leftX = -26;
  static const rightX = 506;

  @override
  void renderFestival(Canvas canvas, String id) {
    for (final (name, x) in [
      ('${id}_yard_left', leftX),
      ('${id}_yard_right', rightX),
    ]) {
      final piece = sheet[name];
      sheet.draw(
        canvas,
        name,
        x - piece.width ~/ 2,
        InnLayout.groundY - piece.height + 1,
        game.shaded,
      );
    }
    if (sheet.sprites['${id}_ground'] case final tile?) {
      final view = game.camera.visibleWorldRect;
      final first = (view.left / tile.width).floor();
      for (var i = first; i * tile.width < view.right; i++) {
        sheet.draw(
          canvas,
          '${id}_ground',
          i * tile.width,
          InnLayout.groundY - 2,
          game.shaded,
        );
      }
    }
  }
}

/// Fireflies, which know no walls: they come into the inn as well.
class FireflyLayer extends _FestivalLayer {
  new() : super(priority: InnLayer.firefly);

  static const _flies = 40;

  final Paint _light = Paint()..isAntiAlias = false;

  @override
  void renderFestival(Canvas canvas, String id) {
    if (FestiveAir.of[id] is! Fireflies || !game.phase.isDark) return;
    final bounds = InnLayout.boundsOf(game.state.inn);
    final random = SeededRandom.from([11]);
    for (var i = 0; i < _flies; i++) {
      final homeX = bounds.left + random.nextInt(bounds.width.toInt());
      final homeY = InnLayout.groundY - 8 - random.nextInt(110);
      final turn = random.nextInt(628) / 100;
      final speed = 0.3 + random.nextInt(30) / 100;
      final x = homeX + 12 * math.sin(seconds * speed + turn);
      final y = homeY + 7 * math.sin(seconds * speed * 1.7 + turn * 2);
      // Slowly brighter and darker, each in its own time.
      final glow = math.sin(seconds * 1.3 + turn * 3);
      if (glow < -0.4) continue;
      final spot = Offset(x.floorToDouble(), y.floorToDouble());
      if (glow > 0.2) {
        canvas.drawRect(
          (spot - const Offset(1, 1)) & const Size(3, 3),
          _light..color = NightPalette.lamp.withAlpha(90),
        );
      }
      canvas.drawRect(
        spot & const Size(1, 1),
        _light..color = NightPalette.lamp,
      );
    }
  }
}

/// A garland below the ceiling of every room that is open and in shape.
class GarlandLayer extends _FestivalLayer {
  new() : super(priority: InnLayer.garland);

  @override
  void renderFestival(Canvas canvas, String id) {
    final visible = game.camera.visibleWorldRect;
    for (final area in game.state.inn.areas.values) {
      // The garden has no ceiling.
      if (area.id == AreaId.garden ||
          area.look == DamageLook.wrecked ||
          !InnLayout.rectOf(area.id).overlaps(visible)) {
        continue;
      }
      final (x, y) = InnLayout.originOf(area.id);
      sheet.draw(canvas, '${id}_garland', x, y + 2, game.shaded);
      if (game.isLampLit(area)) {
        sheet.draw(canvas, '${id}_garland_lights', x, y + 2, game.lit);
      }
    }
  }
}

/// Snow, petals, leaves, hearts or falling stars, behind the inn.
class FestiveAirLayer extends _FestivalLayer {
  new() : super(priority: InnLayer.air);

  /// The same picture repeats after this many art pixels to each side, so that
  /// nothing ever pops up or vanishes.
  static const square = 192;

  @override
  void renderFestival(Canvas canvas, String id) {
    final air = FestiveAir.of[id];
    if (air is Drift) _drawDrift(canvas, id, air);
    if (air is FallingStars && game.phase.isDark) _drawStars(canvas);
  }

  void _drawDrift(Canvas canvas, String id, Drift drift) {
    final view = game.camera.visibleWorldRect.inflate(8);
    final bottom = math.min(view.bottom, InnLayout.groundY.toDouble());
    if (view.top >= bottom) return;
    final sprite = sheet['${id}_drift'];
    final time = seconds;
    final random = SeededRandom.from([13]);
    final places = <double>[];
    final pictures = <double>[];
    for (var i = 0; i < drift.count; i++) {
      final startX = random.nextInt(square);
      final startY = random.nextInt(square);
      final turn = random.nextInt(628) / 100;
      // The far ones are slower.
      final pace = 0.6 + random.nextInt(60) / 100;
      final sway = drift.sway * math.sin(time * pace + turn);
      final x = (startX + drift.wind * pace * time + sway) % square;
      final y = (startY + drift.fall * pace * time) % square;
      final frame = sprite.source(
        i + time * 1000 ~/ sprite.frameTime.inMilliseconds,
      );
      final firstColumn = ((view.left - x) / square).ceil();
      final firstRow = ((view.top - y) / square).ceil();
      for (
        var left = firstColumn * square + x.floorToDouble();
        left < view.right;
        left += square
      ) {
        for (
          var top = firstRow * square + y.floorToDouble();
          top < bottom;
          top += square
        ) {
          // No turn and no scaling, only a place.
          places.addAll([1, 0, left, top]);
          pictures.addAll([frame.left, frame.top, frame.right, frame.bottom]);
        }
      }
    }
    canvas.drawRawAtlas(
      sheet.image,
      Float32List.fromList(places),
      Float32List.fromList(pictures),
      Int32List(places.length ~/ 4)
        ..fillRange(0, places.length ~/ 4, game.phase.shade.toARGB32()),
      BlendMode.modulate,
      null,
      game.plain,
    );
  }

  final Paint _trail = Paint()..isAntiAlias = false;

  /// Each lane shows one star after the other, at another place every time.
  void _drawStars(Canvas canvas) {
    const lanes = 4;
    const pause = 3.2;
    const flight = 1.1;
    const length = 22;
    final bounds = InnLayout.boundsOf(game.state.inn);
    for (var lane = 0; lane < lanes; lane++) {
      // The first ones are halfway when the scene starts, for still pictures.
      final time = seconds + 0.5 + lane * 0.12 + (lane.isOdd ? 1.6 : 0);
      final number = time ~/ pause;
      final t = (time - number * pause) / flight;
      if (t >= 1) continue;
      final random = SeededRandom.from([17, lane, number]);
      final startX = bounds.left + 20 + random.nextInt(bounds.width.toInt());
      final startY = bounds.top - 10 + random.nextInt(90);
      final head = (t * 60).floor();
      // It grows, and then fades from its tail on.
      final tail = math.max(0, head - length);
      for (var step = tail; step <= head; step++) {
        final fade = (step - tail + 1) / (head - tail + 1) * (1 - t * t);
        canvas.drawRect(
          Rect.fromLTWH(
            startX - step * 2.0,
            startY + step.toDouble(),
            step == head ? 3 : 2,
            step == head ? 2 : 1,
          ),
          _trail..color = NightPalette.star.withValues(alpha: fade),
        );
      }
    }
  }
}
