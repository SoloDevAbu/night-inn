import 'dart:convert';

import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/inn/placement_rules.dart';

/// A decoration as it is sold and shown.
final class DecorationItem extends Value {
  const new({
    required this.decoration,
    required this.footprint,
    required this.look,
  });

  final Decoration decoration;
  final Footprint footprint;

  /// What the sprite shows, in words.
  final String look;

  String get id => decoration.id;
  String get name => decoration.name;
  int get price => decoration.price;

  @override
  List<Object?> get props => [decoration, footprint, look];
}

/// Everything that the shop sells, in order.
///
/// Decoration ids are saved on phones and name the sprites, so never change
/// one.
final class DecorationCatalog {
  new(Iterable<DecorationItem> items)
    : items = List.unmodifiable(items),
      _byId = {for (final item in items) item.id: item} {
    if (_byId.length != this.items.length) {
      throw const FormatException('Two decorations have the same id');
    }
  }

  /// Reads the content file. Throws a [FormatException] that names the
  /// decoration if something is wrong with it.
  factory parse(String source) {
    if (jsonDecode(source) case {'decorations': final List<Object?> entries}) {
      return DecorationCatalog(entries.map(_parseItem));
    }
    throw const FormatException('Needs a list of "decorations"');
  }

  static DecorationItem _parseItem(Object? entry) {
    if (entry
        case {
          'id': final String id,
          'name': final String name,
          'price': final int price,
          'mount': final String mountName,
          'columns': final int columns,
          'rows': final int rows,
          'areas': final List<Object?> areaNames,
          'look': final String look,
        }
        when price > 0) {
      final mount = Mount.values.asNameMap()[mountName];
      final areas = {
        for (final name in areaNames) ?AreaId.values.asNameMap()[name],
      };
      if (mount != null &&
          areas.isNotEmpty &&
          areas.length == areaNames.length &&
          columns > 0 &&
          columns <= PlacementRules.columns &&
          rows > 0 &&
          rows <= PlacementRules.wallRows) {
        return DecorationItem(
          decoration: Decoration(
            id: id,
            name: name,
            price: price,
            areas: areas,
          ),
          footprint: Footprint(columns: columns, rows: rows, mount: mount),
          look: look,
        );
      }
    }
    throw FormatException('Not a decoration: $entry');
  }

  final List<DecorationItem> items;
  final Map<String, DecorationItem> _byId;

  /// Null for an id that this version of the app does not know.
  DecorationItem? operator [](String id) => _byId[id];

  /// What takes up space in the rooms, apart from the one called [except].
  List<Placed> placed(Iterable<OwnedDecoration> owned, {String? except}) => [
    for (final piece in owned)
      if ((piece.placement, _byId[piece.decorationId])
          case (final placement?, final item?) when piece.id != except)
        (footprint: item.footprint, placement: placement),
  ];
}
