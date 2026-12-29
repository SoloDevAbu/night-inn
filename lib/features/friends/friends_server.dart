import 'package:flutter/widgets.dart' show StringCharacters;
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/domain/core/seeded_random.dart';
import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/friends/friend_rules.dart';
import 'package:night_inn/domain/friends/gift.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';

/// A name that someone else chose, short enough for every screen. This app
/// allows 24 characters, but the server takes 200 code points from any other
/// program, and a name must never push the way to block someone off the screen.
String _short(String name) {
  const mostCharacters = 24;
  // One character can be many code points that each take up space.
  const mostCodePoints = 48;
  final kept = StringBuffer();
  var characters = 0;
  var codePoints = 0;
  for (final character in name.characters) {
    characters++;
    codePoints += character.runes.length;
    if (characters > mostCharacters || codePoints > mostCodePoints) {
      if (kept.isEmpty) {
        kept.write(String.fromCharCodes(name.runes.take(mostCharacters)));
      }
      return '$kept…';
    }
    kept.write(character);
  }
  return name;
}

/// Whoever types in [code] becomes a friend.
final class FriendCode extends Value {
  const new({required this.code, required this.expiresAt});

  final String code;
  final DateTime expiresAt;

  @override
  List<Object?> get props => [code, expiresAt];
}

/// What came of typing in a code. The names are those of the server, in camel
/// case.
enum AddResult {
  added,
  alreadyFriends,
  ownCode,
  unknownCode,
  blocked,
  full,
  friendFull,
  tooManyTries,
}

final class Friend extends Value {
  new({
    required this.id,
    required String name,
    String? innName,
    Iterable<GiftKind> sent = const [],
  }) : name = _short(name),
       innName = innName == null ? null : _short(innName),
       sent = Set.unmodifiable(sent);

  final String id;
  final String name;

  /// Null until their app has shown the inn to the server.
  final String? innName;

  /// What they cannot get right now, because it was sent today or because the
  /// last one is not open yet.
  final Set<GiftKind> sent;

  @override
  List<Object?> get props => [id, name, innName, sent];
}

/// The inn of a friend, as it was when their phone last had a connection.
final class FriendInn extends Value {
  new({
    required this.inn,
    required Iterable<OwnedDecoration> decorations,
    required Iterable<String> guestIds,
  }) : decorations = List.unmodifiable(decorations),
       guestIds = List.unmodifiable(guestIds);

  /// Reads a row of the `inns` table. Throws a [FormatException] if this
  /// version of the app cannot show it.
  factory parse(String ownerId, Map<String, Object?> row) {
    if (row case {
      'name': final String name,
      'areas': final List<Object?> areas,
      'decorations': final List<Object?> decorations,
      'guests': final List<Object?> guests,
    }) {
      final rooms = [for (final area in areas) ?_area(area)];
      if (rooms.any((room) => room.id == AreaId.lobby)) {
        return FriendInn(
          inn: Inn(
            id: ownerId,
            name: _short(name),
            // Its guests walk around in their own way, the same on every visit.
            seed: SeededRandom.from(ownerId.codeUnits).nextInt(1 << 31),
            areas: rooms,
          ),
          decorations: [
            for (final (index, item) in decorations.indexed)
              ?_decoration('$index', item),
          ],
          // As many as the app of an owner sends.
          guestIds: guests.whereType<String>().toSet().take(12),
        );
      }
    }
    throw const FormatException('Not an inn');
  }

  /// Null for one from a newer version of the app.
  static Area? _area(Object? area) => switch (area) {
    {'id': final String id, 'level': final int level, 'damage': final int hurt}
        when AreaId.values.asNameMap().containsKey(id) &&
            level >= 1 &&
            level <= Area.maxLevel &&
            hurt >= 0 &&
            hurt <= Area.maxDamage =>
      Area(AreaId.values.byName(id), level: level, damage: hurt),
    _ => null,
  };

  static OwnedDecoration? _decoration(String id, Object? item) =>
      switch (item) {
        {
          'decoration_id': final String decorationId,
          'area': final String area,
          'x': final int x,
          'y': final int y,
        }
            when AreaId.values.asNameMap().containsKey(area) =>
          OwnedDecoration(
            id: id,
            decorationId: decorationId,
            placement: Placement(area: AreaId.values.byName(area), x: x, y: y),
          ),
        _ => null,
      };

  final Inn inn;
  final List<OwnedDecoration> decorations;
  final List<String> guestIds;

  /// Without what a visitor who has opened [ownAreas] should not find out.
  FriendInn seenBy(Set<AreaId> ownAreas) {
    final visible = FriendRules.visibleAreas(inn, ownAreas: ownAreas);
    return FriendInn(
      inn: Inn(
        id: inn.id,
        name: inn.name,
        seed: inn.seed,
        areas: inn.areas.values.where((area) => visible.contains(area.id)),
      ),
      decorations: decorations.where(
        (item) => visible.contains(item.placement?.area),
      ),
      guestIds: guestIds,
    );
  }

  @override
  List<Object?> get props => [inn, decorations, guestIds];
}

final class BlockedPerson extends Value {
  new({required this.id, required String name}) : name = _short(name);

  final String id;

  /// As it was when they were blocked.
  final String name;

  @override
  List<Object?> get props => [id, name];
}

/// The server knows these by name, so do not rename.
enum ReportReason { name, harassment, other }

/// Everything about friends that needs the server. All of it is for the user
/// who is signed in.
abstract interface class FriendsServer {
  /// The user's own name, as friends see it.
  Future<Reply<String>> loadName();
  Future<Reply<void>> rename(String name);

  /// The user's code. With [renew], the old one stops working.
  Future<Reply<FriendCode>> loadCode({bool renew = false});
  Future<Reply<AddResult>> addFriend(String code);

  Future<Reply<List<Friend>>> loadFriends();
  Future<Reply<void>> removeFriend(String id);

  /// Null if the friend's app has not sent an inn yet.
  Future<Reply<FriendInn?>> loadInn(String friendId);

  /// The code of the [Failed] reply to [send] when the friend cannot get
  /// another gift of that kind yet.
  static const alreadySent = '23505';
  Future<Reply<void>> send({
    required String id,
    required String friendId,
    required GiftKind kind,
    required String contentId,
  });

  /// What waits to be opened, oldest first.
  Future<Reply<List<Gift>>> loadGifts();
  Future<Reply<void>> markOpened(Iterable<String> giftIds);

  /// Also ends the friendship. With a [reason], the owner of the app hears
  /// about it.
  Future<Reply<void>> block(String id, {ReportReason? reason});
  Future<Reply<List<BlockedPerson>>> loadBlocked();
  Future<Reply<void>> unblock(String id);
}
