import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';

/// Where a decoration belongs in a room.
enum Mount { floor, wall }

/// The space that a decoration takes, in tiles.
final class Footprint extends Value {
  new({required this.columns, required this.rows, required this.mount}) {
    RangeError.checkValueInInterval(
      columns,
      1,
      PlacementRules.columns,
      'columns',
    );
    RangeError.checkValueInInterval(
      rows,
      1,
      mount == Mount.wall ? PlacementRules.wallRows : PlacementRules.rows,
      'rows',
    );
  }

  final int columns;
  final int rows;
  final Mount mount;

  @override
  List<Object?> get props => [columns, rows, mount];
}

/// A decoration that already stands in the room.
typedef Placed = ({Footprint footprint, Placement placement});

/// Decides where decorations can stand. An area is a grid of [columns] by
/// [rows] tiles.
abstract final class PlacementRules {
  static const columns = 10;
  static const rows = 6;

  /// How many rows of tiles the wall has. The floor is below them.
  static const wallRows = 5;

  /// The spot nearest to [wanted] that is inside the area. What stands on the
  /// floor stays there.
  static Placement nearest(Footprint footprint, Placement wanted) => Placement(
    area: wanted.area,
    x: wanted.x.clamp(0, columns - footprint.columns),
    y: switch (footprint.mount) {
      Mount.floor => rows - footprint.rows,
      Mount.wall => wanted.y.clamp(0, wallRows - footprint.rows),
    },
  );

  /// Whether the spot is free. Guests need the stairs, and two decorations
  /// cannot share a tile.
  static bool fits(
    Footprint footprint,
    Placement placement,
    Iterable<Placed> others,
  ) =>
      placement == nearest(footprint, placement) &&
      !(_hasStairs(placement.area) &&
          _reaches(footprint, placement, _stairs)) &&
      !others.any(
        (other) =>
            other.placement.area == placement.area &&
            _reaches(footprint, placement, (
              left: other.placement.x,
              top: other.placement.y,
              right: other.placement.x + other.footprint.columns,
              bottom: other.placement.y + other.footprint.rows,
            )),
      );

  /// A free spot in [area], as far left as possible and at eye level. Null if
  /// the area is full.
  static Placement? firstFree(
    Footprint footprint,
    AreaId area,
    Iterable<Placed> others,
  ) {
    final heights = switch (footprint.mount) {
      Mount.floor => [rows - footprint.rows],
      Mount.wall => [
        for (var y = 0; y <= wallRows - footprint.rows; y++) y,
      ]..sort((a, b) => (a - 1).abs().compareTo((b - 1).abs())),
    };
    for (final y in heights) {
      for (var x = 0; x <= columns - footprint.columns; x++) {
        final placement = Placement(area: area, x: x, y: y);
        if (fits(footprint, placement, others)) return placement;
      }
    }
    return null;
  }

  /// The door to the stairs, in the areas that are above each other.
  static const _Box _stairs = (
    left: columns - 2,
    top: 2,
    right: columns,
    bottom: rows,
  );

  static bool _hasStairs(AreaId area) => switch (area) {
    AreaId.lobby || AreaId.bedrooms || AreaId.tower || AreaId.basement => true,
    AreaId.kitchen || AreaId.garden => false,
  };

  static bool _reaches(Footprint footprint, Placement placement, _Box box) =>
      placement.x < box.right &&
      placement.x + footprint.columns > box.left &&
      placement.y < box.bottom &&
      placement.y + footprint.rows > box.top;
}

typedef _Box = ({int left, int top, int right, int bottom});
