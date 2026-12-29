import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/components.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/core/seeded_random.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/game/inn/day_phase.dart';
import 'package:night_inn/game/inn/inn_game.dart';
import 'package:night_inn/game/inn/inn_layout.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';

/// Sky, stars, moon or sun, and clouds.
class SkyLayer extends Component with HasGameReference<InnGame> {
  new() : super(priority: InnLayer.sky);

  /// Stars are scattered square by square, for as much sky as is in view.
  static const _starSquare = 64;
  static const _starsPerSquare = 4;
  static const _starGroups = 4;

  (int, int, int, int)? _starryView;

  /// By group, as x and y in turn.
  List<Float32List> _stars = const [];

  void _scatterStars(Rect view) {
    final squares = (
      (view.left / _starSquare).floor(),
      (view.top / _starSquare).floor(),
      (view.right / _starSquare).ceil(),
      (math.min(view.bottom, InnLayout.groundY) / _starSquare).ceil(),
    );
    if (squares == _starryView) return;
    _starryView = squares;
    final (left, top, right, bottom) = squares;
    final points = List.generate(_starGroups, (_) => <double>[]);
    for (var column = left; column < right; column++) {
      for (var row = top; row < bottom; row++) {
        // A square always has the same stars, so they stay in their place.
        final random = SeededRandom.from([7, column, row]);
        for (final group in points) {
          for (var i = 0; i < _starsPerSquare; i++) {
            // Points are drawn around their center.
            group
              ..add(column * _starSquare + random.nextInt(_starSquare) + 0.5)
              ..add(row * _starSquare + random.nextInt(_starSquare) + 0.5);
          }
        }
      }
    }
    _stars = [for (final group in points) Float32List.fromList(group)];
  }

  final Paint _fill = Paint()..isAntiAlias = false;
  final Paint _star = Paint()
    ..isAntiAlias = false
    ..strokeWidth = 1
    ..strokeCap = StrokeCap.square;

  @override
  void render(Canvas canvas) {
    final view = game.camera.visibleWorldRect.inflate(1);
    final top = InnLayout.rectOf(InnLayout.topArea(game.state.inn)).top.toInt();
    _drawBands(canvas, view, top);
    if (game.phase.isDark) {
      _drawStars(canvas, view, top);
      game.sprites.exterior.draw(canvas, 'moon', 136, top - 72, game.lit);
    } else {
      _drawSun(canvas, 140, top - 68);
    }
    _drawClouds(canvas, top);
  }

  /// The colors change in steps from above the roof down to the horizon. Rows
  /// that alternate soften each step, the pixel way.
  ///
  /// Each band ends where the next one starts, and all of them at the ground.
  /// Painting the whole view again for each was most of the work of a frame.
  void _drawBands(Canvas canvas, Rect view, int top) {
    const steps = 8;
    const softRows = 3;
    final start = top - 72;
    final height = (InnLayout.groundY - start) ~/ steps;
    final [high, middle, low] = game.phase.sky;
    Color colorOf(int step) {
      final t = step * 2 / steps;
      return t < 1
          ? Color.lerp(high, middle, t)!
          : Color.lerp(middle, low, t - 1)!;
    }

    final bottom = math.min(view.bottom, InnLayout.groundY.toDouble());
    void fill(double from, double to, Color color) {
      final top = math.max(from, view.top);
      final end = math.min(to, bottom);
      if (top >= end) return;
      canvas.drawRect(
        Rect.fromLTRB(view.left, top, view.right, end),
        _fill..color = color,
      );
    }

    fill(view.top, start.toDouble(), high);
    for (var step = 1; step <= steps; step++) {
      final y = start + (step - 1) * height;
      final color = colorOf(step);
      for (var row = softRows; row > 0; row--) {
        fill(y - row * 3.0, y - row * 3.0 + softRows + 1 - row, color);
      }
      fill(y.toDouble(), step == steps ? bottom : y + height.toDouble(), color);
    }
  }

  void _drawStars(Canvas canvas, Rect view, int top) {
    _scatterStars(view);
    canvas
      ..save()
      ..clipRect(
        Rect.fromLTRB(
          view.left,
          view.top,
          view.right,
          // At dusk the horizon is still too bright.
          game.phase == DayPhase.dusk ? top - 32 : InnLayout.groundY + 0.0,
        ),
        doAntiAlias: false,
      );
    final twinkling = game.elapsed.inMilliseconds ~/ 700 % _stars.length;
    for (final (group, stars) in _stars.indexed) {
      canvas.drawRawPoints(
        PointMode.points,
        stars,
        _star
          ..color = group == twinkling
              ? NightPalette.starDim
              : NightPalette.star,
      );
    }
    canvas.restore();
  }

  void _drawSun(Canvas canvas, int x, int y) {
    PixelCanvas(canvas, scale: 1)
      ..rect(x + 4, y, 8, 16, NightPalette.lamp)
      ..rect(x, y + 4, 16, 8, NightPalette.lamp)
      ..rect(x + 2, y + 2, 12, 12, NightPalette.lamp)
      ..rect(x + 4, y + 2, 8, 12, NightPalette.moon)
      ..rect(x + 2, y + 4, 12, 8, NightPalette.moon);
  }

  void _drawClouds(Canvas canvas, int top) {
    // A row of clouds without an end, so none ever pops up or vanishes.
    const gap = 260;
    const kinds = [
      ('cloud', 0, 58),
      ('cloud_small', 10, 30),
      ('cloud', -40, 74),
    ];
    final drift = 20 + game.elapsed.inMilliseconds ~/ 1000;
    final view = game.camera.visibleWorldRect;
    // The shifts move a cloud by less than a gap.
    final first = (view.left - drift) ~/ gap - 2;
    final last = (view.right - drift) ~/ gap + 2;
    for (var i = first; i <= last; i++) {
      final (name, shift, height) = kinds[i % kinds.length];
      game.sprites.exterior.draw(
        canvas,
        game.phase == DayPhase.day ? '${name}_day' : name,
        i * gap + shift + drift,
        top - height,
        game.shaded,
      );
    }
  }
}

/// The ground, trees, and the outside of the building.
class ExteriorLayer extends Component with HasGameReference<InnGame> {
  new() : super(priority: InnLayer.exterior);

  /// What stands around the inn, from back to front, by its left side.
  static const _scenery = [
    ('pine', -128),
    ('pine', -84),
    ('gravestone', -52),
    ('tree', -190),
    ('bush', -104),
    ('pine', 484),
    ('tree', 508),
    ('bush', 556),
  ];

  final Paint _earth = Paint()
    ..isAntiAlias = false
    // The lowest color of the ground sprite, which this goes on from.
    ..color = const Color(0xFF2A1B2E);

  @override
  void render(Canvas canvas) {
    final exterior = game.sprites.exterior;
    final view = game.camera.visibleWorldRect.inflate(1);
    const groundY = InnLayout.groundY;

    canvas.drawRect(
      Rect.fromLTRB(view.left, groundY + 0.0, view.right, view.bottom + 1),
      _earth..colorFilter = game.shaded.colorFilter,
    );
    for (final (name, x) in _scenery) {
      exterior.draw(
        canvas,
        name,
        x,
        groundY - exterior[name].height,
        game.shaded,
      );
    }
    _drawBuilding(canvas);

    final tile = exterior['ground'];
    final firstTile = (view.left / tile.width).floor();
    for (var i = firstTile; i * tile.width < view.right; i++) {
      // The tips of the grass reach over what stands on it.
      exterior.draw(canvas, 'ground', i * tile.width, groundY - 2, game.shaded);
    }
  }

  void _drawBuilding(Canvas canvas) {
    final exterior = game.sprites.exterior;
    final inn = game.state.inn;
    for (final area in InnLayout.visibleAreas(inn)) {
      final (x, y) = InnLayout.originOf(area);
      final hasOuterWalls =
          area == AreaId.lobby ||
          area == AreaId.bedrooms ||
          area == AreaId.tower;
      if (!hasOuterWalls) continue;
      final left = exterior['wall_left'];
      exterior.draw(canvas, 'wall_left', x - left.width, y, game.shaded);
      if (area == AreaId.lobby) continue;
      exterior.draw(
        canvas,
        'wall_right',
        x + InnLayout.roomWidth,
        y,
        game.shaded,
      );
    }

    final top = InnLayout.topArea(inn);
    final (kitchenX, kitchenY) = InnLayout.originOf(AreaId.kitchen);
    exterior
      // This roof leans against the main building.
      ..draw(
        canvas,
        'roof_kitchen',
        kitchenX,
        kitchenY - exterior['roof_kitchen'].height,
        game.shaded,
      )
      ..draw(canvas, 'sign', -40, 24, game.shaded);
    final roof = 'roof_${top.name}';
    _drawRoof(canvas, roof, top, game.shaded);
    if (game.phase.isDark) {
      _drawRoof(canvas, '${roof}_lights', top, game.lit);
    }
  }

  void _drawRoof(Canvas canvas, String name, AreaId area, Paint paint) {
    final roof = game.sprites.exterior[name];
    final (x, y) = InnLayout.originOf(area);
    game.sprites.exterior.draw(
      canvas,
      name,
      x + (InnLayout.roomWidth - roof.width) ~/ 2,
      y - roof.height,
      paint,
    );
  }
}
