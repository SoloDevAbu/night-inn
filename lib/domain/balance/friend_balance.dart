import 'package:night_inn/domain/friends/gift.dart';
import 'package:night_inn/domain/guest/guest.dart';

/// What friends can do for each other. A friend can send one of each kind per
/// day, so all of this stays small next to what a good night pays.
abstract final class FriendBalance {
  /// Paid to whoever opens a gift. Never zero: the payment is also what makes a
  /// gift count only once.
  static int coins(GiftKind kind) => switch (kind) {
    GiftKind.guest => 5,
    // Monsters are clumsy with their pockets.
    GiftKind.prank => 2,
    GiftKind.present || GiftKind.repair => 1,
  };

  /// How much damage a friend mends, out of 100.
  static const repairPoints = 10;

  /// Rarer guests only come for the sleep of the innkeeper.
  static const Rarity rarestTraveler = Rarity.rare;
}
