import 'dart:ui';

import 'package:flame/components.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/game/inn/inn_crowd.dart';
import 'package:night_inn/game/inn/inn_game.dart';
import 'package:night_inn/game/inn/inn_layout.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';

/// Draws one layer of every room, so that guests can walk from room to room
/// without a wall in front of them.
abstract class _RoomLayer extends Component with HasGameReference<InnGame> {
  new({required super.priority});

  /// [x] and [y] are the top left of [area]. [open] is null while it is locked.
  void renderRoom(Canvas canvas, AreaId area, Area? open, int x, int y);

  @override
  void render(Canvas canvas) {
    final inn = game.state.inn;
    final visible = game.camera.visibleWorldRect;
    for (final area in InnLayout.visibleAreas(inn)) {
      if (!InnLayout.rectOf(area).overlaps(visible)) continue;
      final (x, y) = InnLayout.originOf(area);
      renderRoom(canvas, area, inn.areas[area], x, y);
    }
  }
}

/// The room itself, with holes in its walls.
class RoomBackLayer extends _RoomLayer {
  new() : super(priority: InnLayer.roomBack);

  @override
  void renderRoom(Canvas canvas, AreaId area, Area? open, int x, int y) {
    final names = [
      if (open == null) InnSprites.locked(area) else InnSprites.back(open),
      if (open != null) ?InnSprites.damageBack(open),
    ];
    for (final name in names) {
      game.sprites.rooms.draw(
        canvas,
        name,
        x,
        y,
        game.shaded,
        elapsed: game.elapsed,
      );
    }
  }
}

/// What stands in front of the guests, such as the desk.
class RoomFrontLayer extends _RoomLayer {
  new({super.priority = InnLayer.roomFront});

  bool hasFront(AreaId area) => area != AreaId.bedrooms;

  @override
  void renderRoom(Canvas canvas, AreaId area, Area? open, int x, int y) {
    if (open == null || !hasFront(area)) return;
    game.sprites.rooms.draw(
      canvas,
      InnSprites.front(open),
      x,
      y,
      game.shaded,
      elapsed: game.elapsed,
    );
  }
}

/// The blankets, which cover the sleepers but not those who walk past.
class BedLayer extends RoomFrontLayer {
  new() : super(priority: InnLayer.bed);

  @override
  bool hasFront(AreaId area) => area == AreaId.bedrooms;
}

/// Rubble on the floor.
class DamageLayer extends _RoomLayer {
  new() : super(priority: InnLayer.damage);

  @override
  void renderRoom(Canvas canvas, AreaId area, Area? open, int x, int y) {
    final damage = open == null ? null : InnSprites.damageFront(open);
    if (damage == null) return;
    game.sprites.rooms.draw(
      canvas,
      damage,
      x,
      y,
      game.shaded,
      elapsed: game.elapsed,
    );
  }
}

class LightLayer extends _RoomLayer {
  new() : super(priority: InnLayer.light);

  @override
  void renderRoom(Canvas canvas, AreaId area, Area? open, int x, int y) {
    if (open == null || !game.isLampLit(open)) return;
    game.sprites.rooms.draw(
      canvas,
      InnSprites.lights(area),
      x,
      y,
      game.lit,
      elapsed: game.elapsed,
    );
  }
}

class DecorationLayer extends Component with HasGameReference<InnGame> {
  new() : super(priority: InnLayer.decoration);

  @override
  void render(Canvas canvas) {
    final furniture = game.sprites.furniture;
    for (final decoration in game.state.decorations) {
      final placement = decoration.placement;
      if (placement == null ||
          !game.state.inn.isOpen(placement.area) ||
          // Content can be newer than the art, such as in a friend's inn.
          !furniture.sprites.containsKey(decoration.decorationId)) {
        continue;
      }
      final (x, y) = InnLayout.originOf(placement.area);
      furniture.draw(
        canvas,
        decoration.decorationId,
        x + placement.x * InnLayout.tile,
        y + placement.y * InnLayout.tile,
        game.shaded,
        elapsed: game.elapsed,
      );
    }
  }
}

/// The innkeeper and the guests who are up.
class WalkerLayer extends Component with HasGameReference<InnGame> {
  new({super.priority = InnLayer.walker});

  /// How many pixels above the floor they are.
  int get lift => 0;

  bool shows(InnWalker walker) => walker.pose != WalkerPose.sleep;

  @override
  void render(Canvas canvas) {
    final sprites = game.sprites;
    for (final walker in game.crowd.walkers) {
      if (!walker.isVisible || !shows(walker)) continue;
      final sheet = walker.id == InnCrowd.innkeeperId
          ? sprites.staff
          : sprites.guests;
      final name = '${walker.id}_${walker.pose.name}';
      final sprite = sheet[name];
      sheet.draw(
        canvas,
        name,
        walker.x - sprite.width ~/ 2,
        walker.y - sprite.height - lift,
        game.shaded,
        elapsed: InnGame.tickTime * walker.poseSteps,
        mirrored: walker.facesLeft,
      );
    }
  }
}

class SleeperLayer extends WalkerLayer {
  new() : super(priority: InnLayer.sleeper);

  /// Or their feet would show below the short blankets of a simple bed.
  @override
  int get lift => 1;

  @override
  bool shows(InnWalker walker) => walker.pose == WalkerPose.sleep;
}
