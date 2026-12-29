import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/game/inn/inn_crowd.dart';

/// The art of the inn. assets/sprites/README.md describes the sheets.
class InnSprites {
  new({
    required this.rooms,
    required this.exterior,
    required this.guests,
    required this.staff,
    required this.furniture,
    required this.festivals,
  });

  final PixelSpriteSheet rooms;
  final PixelSpriteSheet exterior;
  final PixelSpriteSheet guests;
  final PixelSpriteSheet staff;
  final PixelSpriteSheet furniture;
  final PixelSpriteSheet festivals;

  /// Whoever loads the sprites calls [dispose] when no scene uses them anymore.
  static Future<InnSprites> load({AssetBundle? bundle}) async {
    final loaded = <PixelSpriteSheet>[];
    Future<PixelSpriteSheet> sheet(String name) async {
      final sheet = await PixelSpriteSheet.load(
        'assets/sprites/$name.json',
        bundle: bundle,
      );
      loaded.add(sheet);
      return sheet;
    }

    try {
      return InnSprites(
        rooms: await sheet('rooms'),
        exterior: await sheet('exterior'),
        guests: await sheet('guests'),
        staff: await sheet('staff'),
        furniture: await sheet('furniture'),
        festivals: await sheet('festivals'),
      );
    } on Object {
      for (final sheet in loaded) {
        sheet.dispose();
      }
      rethrow;
    }
  }

  void dispose() {
    for (final sheet in [
      rooms,
      exterior,
      guests,
      staff,
      furniture,
      festivals,
    ]) {
      sheet.dispose();
    }
  }

  static String back(Area area) => '${area.id.name}_${area.level}_back';
  static String front(Area area) => '${area.id.name}_${area.level}_front';
  static String locked(AreaId area) => '${area.name}_locked';
  static String lights(AreaId area) => '${area.name}_lights';

  /// Damage to the walls. Null for an area without damage.
  static String? damageBack(Area area) => _damage(area, 'back');

  /// Rubble in front of everyone. Null for an area without damage.
  static String? damageFront(Area area) => _damage(area, 'front');

  static String? _damage(Area area, String side) => switch (area.look) {
    DamageLook.none => null,
    final look => '${area.id.name}_${look.name}_$side',
  };

  /// A friend's inn or a newer version of the app may know guests that this one
  /// has no art for. The scene leaves them out.
  bool knows(String guestId) =>
      guests.sprites.containsKey('${guestId}_${WalkerPose.idle.name}');
}

/// Draws the sprites of a sheet at whole art pixels.
extension DrawPixelSprite on PixelSpriteSheet {
  void draw(
    Canvas canvas,
    String name,
    int x,
    int y,
    Paint paint, {
    Duration elapsed = Duration.zero,
    bool mirrored = false,
  }) {
    final sprite = this[name];
    final frame = sprite.frames == 1
        ? 0
        : elapsed.inMilliseconds ~/ sprite.frameTime.inMilliseconds;
    final size = Size(sprite.width.toDouble(), sprite.height.toDouble());
    if (!mirrored) {
      canvas.drawImageRect(
        image,
        sprite.source(frame),
        Offset(x.toDouble(), y.toDouble()) & size,
        paint,
      );
      return;
    }
    canvas
      ..save()
      ..translate(x + size.width, y.toDouble())
      ..scale(-1, 1)
      ..drawImageRect(image, sprite.source(frame), Offset.zero & size, paint)
      ..restore();
  }
}
