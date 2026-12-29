import 'dart:ui';

import 'package:flame/components.dart';
import 'package:flutter/foundation.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/game/inn/inn_game.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';
import 'package:night_inn/game/monsters/monster_cast.dart';

/// Which monsters the scene shows.
final class MonsterScene extends Value {
  new({
    this.sheet,
    Iterable<MonsterAttack> attacks = const [],
    this.isStill = false,
  }) : attacks = List.unmodifiable(attacks);

  /// Null until it is loaded. Until then no monster can be seen.
  final PixelSpriteSheet? sheet;

  /// The attacks of the night that is under way, in order.
  final List<MonsterAttack> attacks;

  /// Whether the user asked for less motion.
  final bool isStill;

  @override
  List<Object?> get props => [sheet, attacks, isStill];
}

/// Draws the monsters in front of the guests of an [InnGame].
class MonsterLayer extends Component with HasGameReference<InnGame> {
  new(this._scene) : super(priority: InnLayer.walker + 5);

  final ValueListenable<MonsterScene> _scene;
  final MonsterCast cast = MonsterCast();

  @override
  void onMount() {
    super.onMount();
    _scene.addListener(_follow);
    _update();
  }

  @override
  void onRemove() {
    _scene.removeListener(_follow);
    super.onRemove();
  }

  void _follow() {
    _update();
    // With less motion no tick follows.
    if (_scene.value.isStill) game.redraw();
  }

  void _update() {
    final MonsterScene(:sheet, :attacks, :isStill) = _scene.value;
    // Or their entrance would be over before anyone can see it.
    if (sheet != null) cast.update(attacks, isStill: isStill);
  }

  @override
  void update(double dt) {
    // Zero is only a redraw.
    if (dt > 0) cast.step();
  }

  @override
  void render(Canvas canvas) {
    final sheet = _scene.value.sheet;
    if (sheet == null) return;
    for (final monster in cast.monsters) {
      // A restored backup can have fewer rooms than the inn that was attacked.
      if (!game.state.inn.isOpen(monster.area)) continue;
      final name = '${monster.kind.name}_${monster.pose.art}';
      final sprite = sheet[name];
      sheet.draw(
        canvas,
        name,
        monster.x - sprite.width ~/ 2,
        monster.y - sprite.height,
        game.shaded,
        elapsed: InnGame.tickTime * monster.poseSteps,
        mirrored: monster.facesLeft,
      );
    }
  }
}
