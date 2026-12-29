import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/balance/friend_balance.dart';
import 'package:night_inn/domain/friends/friend_rules.dart';
import 'package:night_inn/domain/friends/gift.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';

void main() {
  Guest guest({Rarity rarity = Rarity.common, AreaId? area, String? eventId}) =>
      Guest(
        id: 'g',
        name: 'G',
        story: '',
        rarity: rarity,
        area: area,
        eventId: eventId,
      );
  const start = {AreaId.lobby, AreaId.bedrooms};

  test('the rarest guests only come to those who sleep well', () {
    expect(
      Rarity.values.where(
        (rarity) =>
            FriendRules.canVisit(guest(rarity: rarity), openAreas: start),
      ),
      [Rarity.common, Rarity.uncommon, Rarity.rare],
    );
  });

  test('a guest who needs a closed area does not give it away', () {
    final hermit = guest(area: AreaId.basement);
    expect(FriendRules.canVisit(hermit, openAreas: start), isFalse);
    expect(
      FriendRules.canVisit(hermit, openAreas: {...start, AreaId.basement}),
      isTrue,
    );
  });

  test('guests of an event stay with it', () {
    expect(
      FriendRules.canVisit(guest(eventId: 'harvest'), openAreas: start),
      isFalse,
    );
  });

  test('a present fits into an open area and is from no pack or event', () {
    Decoration piece(Set<AreaId> areas, {String? packId, String? eventId}) =>
        Decoration(
          id: 'd',
          name: 'D',
          price: 1,
          areas: areas,
          packId: packId,
          eventId: eventId,
        );
    bool can(Decoration piece) => FriendRules.canGive(piece, openAreas: start);
    expect(can(piece({AreaId.lobby, AreaId.tower})), isTrue);
    expect(can(piece({AreaId.tower})), isFalse);
    expect(can(piece({AreaId.lobby}, packId: 'pack')), isFalse);
    expect(can(piece({AreaId.lobby}, eventId: 'harvest')), isFalse);
  });

  test('a visitor only sees a basement if they have found their own', () {
    final inn = Inn(
      id: 'i',
      name: 'I',
      seed: 1,
      areas: [Area(AreaId.lobby), Area(AreaId.tower), Area(AreaId.basement)],
    );
    expect(FriendRules.visibleAreas(inn, ownAreas: start), {
      AreaId.lobby,
      AreaId.tower,
    });
    expect(
      FriendRules.visibleAreas(inn, ownAreas: {...start, AreaId.basement}),
      contains(AreaId.basement),
    );
  });

  test('every monster has an id that the server accepts', () {
    for (final monster in MonsterKind.values) {
      final id = FriendRules.prankId(monster);
      expect(id, matches(r'^[a-z0-9][a-z0-9_-]{0,63}$'));
      expect(FriendRules.prankster(id), monster);
    }
    expect(FriendRules.prankId(MonsterKind.scrollGoblin), 'scroll_goblin');
    expect(FriendRules.prankster('dragon'), isNull);
  });

  test('every gift pays something, which is how it is counted', () {
    for (final kind in GiftKind.values) {
      expect(FriendBalance.coins(kind), isPositive);
    }
  });
}
