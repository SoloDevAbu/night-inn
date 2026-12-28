import 'dart:ui';

import 'package:night_inn/domain/inn/inn.dart';

/// Where everything stands, in art pixels. (0, 0) is the top left of the lobby
/// and y grows downwards.
///
/// The tower, bedrooms, lobby and basement are stacked. The kitchen and then
/// the garden are to the right of the lobby. assets/sprites/README.md describes
/// the art that is drawn for this.
abstract final class InnLayout {
  static const roomWidth = 160;
  static const roomHeight = 96;

  /// Decorations stand on a grid of these, see `Placement`.
  static const tile = 16;

  /// Where feet stand, from the top of a room.
  static const floorY = 88;

  /// The middle of the stairs door in every stacked room.
  static const stairsX = 144;

  /// The middle of each bed in the bedrooms.
  static const List<int> bedXs = [24, 64, 104];

  /// Where the innkeeper stands behind the desk in the lobby.
  static const deskX = 82;

  /// How far from there guests stay when they stop.
  static const deskRoom = 30;

  /// Where the grass starts. The basement is below it.
  static const int groundY = roomHeight;

  /// How close to the outer walls of a room guests stand.
  static const wallGap = 16;

  static (int, int) originOf(AreaId area) => switch (area) {
    AreaId.lobby => (0, 0),
    AreaId.bedrooms => (0, -roomHeight),
    AreaId.tower => (0, -2 * roomHeight),
    AreaId.basement => (0, roomHeight),
    AreaId.kitchen => (roomWidth, 0),
    AreaId.garden => (2 * roomWidth, 0),
  };

  static Rect rectOf(AreaId area) {
    final (x, y) = originOf(area);
    return Rect.fromLTWH(
      x.toDouble(),
      y.toDouble(),
      roomWidth.toDouble(),
      roomHeight.toDouble(),
    );
  }

  /// Counted from the ground floor. Areas on the same floor are joined, and
  /// every floor can be reached by the stairs.
  static int floorOf(AreaId area) => originOf(area).$2 ~/ roomHeight;

  /// The area at [x] on [floor].
  static AreaId areaOn(int floor, int x) => switch (floor) {
    -2 => AreaId.tower,
    -1 => AreaId.bedrooms,
    1 => AreaId.basement,
    0 when x < roomWidth => AreaId.lobby,
    0 when x < 2 * roomWidth => AreaId.kitchen,
    0 => AreaId.garden,
    _ => throw RangeError.range(floor, -2, 1, 'floor'),
  };

  /// Whether the area can be seen. A locked tower is not built yet, and nobody
  /// should find out about the basement before it opens.
  static bool isVisible(Inn inn, AreaId area) => switch (area) {
    AreaId.tower || AreaId.basement => inn.isOpen(area),
    _ => true,
  };

  static Iterable<AreaId> visibleAreas(Inn inn) =>
      AreaId.values.where((area) => isVisible(inn, area));

  /// Where guests can go. The way to the garden leads through the kitchen, and
  /// nobody wants to sit in a wrecked room. If all of them are wrecked, guests
  /// gather in the lobby.
  static Set<AreaId> walkableAreas(Inn inn) {
    final areas = {
      for (final area in inn.areas.values)
        if (area.look != DamageLook.wrecked &&
            (area.id != AreaId.garden || inn.isOpen(AreaId.kitchen)))
          area.id,
    };
    return areas.isEmpty ? {AreaId.lobby} : areas;
  }

  static AreaId topArea(Inn inn) =>
      inn.isOpen(AreaId.tower) ? AreaId.tower : AreaId.bedrooms;

  static AreaId? areaAt(Inn inn, Offset point) {
    for (final area in visibleAreas(inn)) {
      if (rectOf(area).contains(point)) return area;
    }
    return null;
  }

  /// What the camera may show: the inn with some sky, grass and earth around.
  static Rect boundsOf(Inn inn) {
    const side = 56.0;
    const sky = 80.0;
    const earth = 24.0;
    final bottom = inn.isOpen(AreaId.basement) ? AreaId.basement : AreaId.lobby;
    return Rect.fromLTRB(
      -side,
      rectOf(topArea(inn)).top - sky,
      rectOf(AreaId.garden).right + side,
      rectOf(bottom).bottom + earth,
    );
  }
}
