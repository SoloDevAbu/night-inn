import 'dart:convert';

import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/features/economy/economy.dart';

/// A set of decorations that is bought once, with real money.
final class DecorPack extends Value {
  const new({
    required this.id,
    required this.name,
    required this.story,
    required this.items,
  });

  /// Part of the name of the product in Google Play, and saved on phones, so it
  /// never changes.
  final String id;
  final String name;
  final String story;
  final List<DecorationItem> items;

  /// Reads the content file, and takes the pieces from [catalog]. Throws a
  /// [FormatException] that names the pack if something is wrong with it.
  static List<DecorPack> parseAll(String source, DecorationCatalog catalog) {
    if (jsonDecode(source) case {'packs': final List<Object?> entries}) {
      return [
        for (final entry in entries)
          if (entry
              case {
                'id': final String id,
                'name': final String name,
                'story': final String story,
              }
              when catalog.inPack(id).isNotEmpty)
            DecorPack(
              id: id,
              name: name,
              story: story,
              items: List.unmodifiable(catalog.inPack(id)),
            )
          else
            throw FormatException('Not a pack, or an empty one: $entry'),
      ];
    }
    throw const FormatException('Needs a list of "packs"');
  }

  @override
  List<Object?> get props => [id, name, story, items];
}
