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

/// Every decoration that there is: what the shop sells for coins, in order, and
/// what comes in packs.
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

  /// Reads a content file. Throws a [FormatException] that names the
  /// decoration if something is wrong with it.
  factory parse(String source) {
    if (jsonDecode(source) case {'decorations': final List<Object?> entries}) {
      return DecorationCatalog(entries.map(_parseItem));
    }
    throw const FormatException('Needs a list of "decorations"');
  }

  static DecorationItem _parseItem(Object? entry) {
    if (entry case {
      'id': final String id,
      'name': final String name,
      'mount': final String mountName,
      'columns': final int columns,
      'rows': final int rows,
      'areas': final List<Object?> areaNames,
      'look': final String look,
    }) {
      // It costs coins or comes in a pack, never both.
      final (int price, String? packId) = switch (entry) {
        {'price': _, 'pack': _} => (0, null),
        {'price': final int price} => (price, null),
        {'pack': final String pack} => (0, pack),
        _ => (0, null),
      };
      final mount = Mount.values.asNameMap()[mountName];
      final event = entry['event'];
      final areas = {
        for (final name in areaNames) ?AreaId.values.asNameMap()[name],
      };
      if ((price > 0 || packId != null) &&
          event is String? &&
          // A pack that is paid for is never out of season.
          (event == null || packId == null) &&
          mount != null &&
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
            packId: packId,
            eventId: event,
          ),
          footprint: Footprint(columns: columns, rows: rows, mount: mount),
          look: look,
        );
      }
    }
    throw FormatException('Not a decoration: $entry');
  }

  final List<DecorationItem> items;

  /// What the shop sells for coins all year.
  Iterable<DecorationItem> get forCoins => items.where(
    (item) => item.decoration.packId == null && item.decoration.eventId == null,
  );

  /// What the shop sells for coins during a seasonal event.
  Iterable<DecorationItem> inEvent(String eventId) =>
      items.where((item) => item.decoration.eventId == eventId);

  Iterable<DecorationItem> inPack(String packId) =>
      items.where((item) => item.decoration.packId == packId);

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
