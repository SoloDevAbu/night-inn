import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/inn/inn.dart';

/// A decoration as written in the content files.
final class Decoration extends Value {
  new({
    required this.id,
    required this.name,
    required this.price,
    required Set<AreaId> areas,
    this.packId,
    this.eventId,
  }) : areas = Set.unmodifiable(areas) {
    RangeError.checkNotNegative(price, 'price');
  }

  final String id;
  final String name;

  /// In coins.
  final int price;

  /// Where it may stand.
  final Set<AreaId> areas;

  /// The decoration pack that contains it. Null when it is sold for coins.
  final String? packId;

  /// Sold only during this seasonal event. Whoever has one keeps it. Null for
  /// what is there all year.
  final String? eventId;

  @override
  List<Object?> get props => [id, name, price, areas, packId, eventId];
}

/// Where a decoration stands, in tiles from the top left of the area.
final class Placement extends Value {
  const new({required this.area, required this.x, required this.y});

  final AreaId area;
  final int x;
  final int y;

  @override
  List<Object?> get props => [area, x, y];
}

/// One decoration that the user owns. Damage never removes it.
final class OwnedDecoration extends Value {
  const new({required this.id, required this.decorationId, this.placement});

  final String id;
  final String decorationId;

  /// Null while it is in storage.
  final Placement? placement;

  OwnedDecoration placeAt(Placement placement) =>
      OwnedDecoration(id: id, decorationId: decorationId, placement: placement);

  OwnedDecoration store() =>
      OwnedDecoration(id: id, decorationId: decorationId);

  @override
  List<Object?> get props => [id, decorationId, placement];
}
