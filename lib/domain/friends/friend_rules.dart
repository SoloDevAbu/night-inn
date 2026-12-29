import 'package:night_inn/domain/balance/friend_balance.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';

/// What may go from one inn to another. The sender's app offers nothing else,
/// and the recipient's app checks it again.
abstract final class FriendRules {
  /// Whether [guest] may visit an inn with these [openAreas]. One who needs an
  /// area that is still closed would give away that it exists.
  static bool canVisit(Guest guest, {required Set<AreaId> openAreas}) =>
      guest.rarity.index <= FriendBalance.rarestTraveler.index &&
      guest.eventId == null &&
      (guest.area == null || openAreas.contains(guest.area));

  /// Whether [decoration] can be given to an inn with these [openAreas]. What
  /// belongs to a paid pack cannot be given away. A piece of a seasonal event
  /// neither: the gift could be opened long after the event.
  static bool canGive(
    Decoration decoration, {
    required Set<AreaId> openAreas,
  }) =>
      decoration.packId == null &&
      decoration.eventId == null &&
      decoration.areas.any(openAreas.contains);

  /// [inn] as somebody sees it who has opened [ownAreas]. The basement is a
  /// secret that everyone finds for themselves.
  static Set<AreaId> visibleAreas(Inn inn, {required Set<AreaId> ownAreas}) => {
    for (final area in inn.areas.keys)
      if (area != AreaId.basement || ownAreas.contains(area)) area,
  };

  static String prankId(MonsterKind monster) => monster.name
      .replaceAllMapped(RegExp('[A-Z]'), (letter) => '_${letter[0]}')
      .toLowerCase();

  /// Null for a monster that this version of the app does not know.
  static MonsterKind? prankster(String contentId) => MonsterKind.values
      .where((monster) => prankId(monster) == contentId)
      .firstOrNull;
}
