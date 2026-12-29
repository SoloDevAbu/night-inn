import 'dart:ui';

import 'package:flame/components.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/core/seeded_random.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/game/inn/inn_game.dart';
import 'package:night_inn/game/inn/inn_layout.dart';

/// What can happen to an area while somebody is looking.
enum AreaChange {
  hurt(motes: 12, ticks: 14),
  mended(motes: 14, ticks: 20),
  upgraded(motes: 24, ticks: 26),
  opened(motes: 40, ticks: 32);

  new({required this.motes, required this.ticks});

  /// How many sparkles or puffs of dust fly.
  final int motes;

  /// Until the last one is gone, in steps of [InnGame.tickTime].
  final int ticks;

  /// What happened to each area between two looks at the same inn.
  static Map<AreaId, AreaChange> between(Inn before, Inn after) => {
    for (final area in after.areas.values)
      area.id: ?_of(before.areas[area.id], area),
  };

  static AreaChange? _of(Area? before, Area after) => switch (before) {
    null => opened,
    Area(:final level) when after.level > level => upgraded,
    Area(:final damage) when after.damage < damage => mended,
    Area(:final damage) when after.damage > damage => hurt,
    _ => null,
  };
}

/// Lets a room sparkle when it gets better, and raises dust when a monster hits
/// it. It waits while nobody can see the inn, and does nothing when the user
/// asks for less motion, because then no tick comes.
class SparkleLayer extends Component with HasGameReference<InnGame> {
  new() : super(priority: InnLayer.sparkle);

  final Map<AreaId, ({AreaChange change, int age})> _bursts = {};
  Inn? _seen;

  /// The areas where something is flying now.
  Map<AreaId, AreaChange> get bursts => {
    for (final MapEntry(:key, :value) in _bursts.entries) key: value.change,
  };

  final Paint _paint = Paint()..isAntiAlias = false;

  @override
  void onMount() {
    super.onMount();
    _seen = game.state.inn;
  }

  @override
  void update(double dt) {
    final inn = game.state.inn;
    if (dt == 0) {
      // Only a redraw. Without motion there is nothing to catch up on later.
      if (game.isStill) {
        _seen = inn;
        _bursts.clear();
      }
      return;
    }
    _bursts
      ..updateAll((_, burst) => (change: burst.change, age: burst.age + 1))
      ..removeWhere((_, burst) => burst.age >= burst.change.ticks);
    final seen = _seen;
    if (seen != null && seen != inn) {
      for (final MapEntry(:key, :value) in AreaChange.between(
        seen,
        inn,
      ).entries) {
        _bursts[key] = (change: value, age: 0);
      }
    }
    _seen = inn;
  }

  @override
  void render(Canvas canvas) {
    for (final MapEntry(key: area, value: burst) in _bursts.entries) {
      final (left, top) = InnLayout.originOf(area);
      final random = SeededRandom.from([area.index, burst.change.index]);
      for (var i = 0; i < burst.change.motes; i++) {
        // Each has a place and a moment of its own.
        final x = left + 6 + random.nextInt(InnLayout.roomWidth - 12);
        final y = top + 10 + random.nextInt(InnLayout.floorY - 14);
        final age = burst.age - random.nextInt(burst.change.ticks - 7);
        if (age < 0 || age >= 8) continue;
        if (burst.change == AreaChange.hurt) {
          _drawDust(canvas, x, top + InnLayout.floorY - 2, age);
        } else {
          _drawSparkle(canvas, x, y - age ~/ 2, age, isGold: i.isEven);
        }
      }
    }
  }

  /// A star that opens and closes.
  void _drawSparkle(
    Canvas canvas,
    int x,
    int y,
    int age, {
    required bool isGold,
  }) {
    _paint.color = isGold ? NightPalette.lamp : NightPalette.star;
    final reach = const [0, 1, 2, 3, 2, 1, 1, 0][age];
    _dot(canvas, x - reach, y, 2 * reach + 1, 1);
    _dot(canvas, x, y - reach, 1, 2 * reach + 1);
  }

  /// A puff that rises from the floor and thins out.
  void _drawDust(Canvas canvas, int x, int floor, int age) {
    _paint.color = NightPalette.controlEdge.withAlpha(200 - age * 22);
    final size = 3 + age ~/ 2;
    _dot(canvas, x - size ~/ 2, floor - age - size, size, size);
  }

  void _dot(Canvas canvas, int x, int y, int width, int height) =>
      canvas.drawRect(
        Rect.fromLTWH(
          x.toDouble(),
          y.toDouble(),
          width.toDouble(),
          height.toDouble(),
        ),
        _paint,
      );
}
