import 'dart:convert';

import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/inn.dart';

/// A guest together with a description of their picture.
final class GuestProfile extends Value {
  const new({required this.guest, required this.look});

  final Guest guest;

  /// What the sprite shows, in words, for people who use a screen reader.
  final String look;

  @override
  List<Object?> get props => [guest, look];
}

/// Everyone who may visit, in the order of the guest book.
///
/// Guest ids are saved on phones and name the sprites, so never change one.
final class GuestCatalog {
  new(Iterable<GuestProfile> profiles)
    : profiles = List.unmodifiable(profiles),
      _byId = {for (final profile in profiles) profile.guest.id: profile} {
    if (_byId.length != this.profiles.length) {
      throw const FormatException('Two guests have the same id');
    }
  }

  /// Reads the content file. Throws a [FormatException] that names the guest
  /// if something is wrong with it.
  factory parse(String source) {
    if (jsonDecode(source) case {'guests': final List<Object?> entries}) {
      return GuestCatalog(entries.map(_parseGuest));
    }
    throw const FormatException('Needs a list of "guests"');
  }

  static const _keys = {
    'id',
    'name',
    'rarity',
    'area',
    'event',
    'look',
    'story',
  };

  static GuestProfile _parseGuest(Object? entry) {
    // A misspelled "area" would let a guest of the secret basement into every
    // inn, so nothing unknown gets through.
    if (entry is Map && !_keys.containsAll(entry.keys)) {
      throw FormatException('Unknown key in guest: $entry');
    }
    if (entry case {
      'id': final String id,
      'name': final String name,
      'rarity': final String rarityName,
      'look': final String look,
      'story': final String story,
    }) {
      final rarity = Rarity.values.asNameMap()[rarityName];
      final areaName = entry['area'];
      final area = AreaId.values.asNameMap()[areaName];
      final event = entry['event'];
      if (rarity != null &&
          (areaName == null || area != null) &&
          event is String?) {
        return GuestProfile(
          guest: Guest(
            id: id,
            name: name,
            story: story,
            rarity: rarity,
            area: area,
            eventId: event,
          ),
          look: look,
        );
      }
    }
    throw FormatException('Not a guest: $entry');
  }

  final List<GuestProfile> profiles;
  final Map<String, GuestProfile> _byId;

  /// What the arrival rules choose from.
  Iterable<Guest> get guests => profiles.map((profile) => profile.guest);

  /// Null for an id that this version of the app does not know.
  GuestProfile? operator [](String id) => _byId[id];
}
