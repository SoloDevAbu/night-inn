import 'package:night_inn/domain/balance/balance.dart';
import 'package:night_inn/domain/core/seeded_random.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night_score.dart';

/// Decides who arrives in the morning.
abstract final class ArrivalRules {
  /// [streak] is the streak with this night included. A longer one brings
  /// rarer guests. Nobody arrives twice on one morning.
  static List<Guest> arrivals({
    required NightGrade grade,
    required int streak,
    required Iterable<Guest> catalog,
    required GuestBook book,
    required Set<AreaId> openAreas,
    required Set<String> activeEventIds,
    required SeededRandom random,
  }) {
    final waiting = [
      for (final guest in catalog)
        if ((guest.area == null || openAreas.contains(guest.area)) &&
            (guest.eventId == null || activeEventIds.contains(guest.eventId)))
          guest,
    ];
    final count = switch (grade) {
      NightGrade.wonderful => Balance.wonderfulGuests,
      NightGrade.good => Balance.goodGuests,
      NightGrade.rough => random.chance(Balance.roughGuestChance) ? 1 : 0,
      NightGrade.haunted => 0,
    };

    final arrivals = <Guest>[];
    while (arrivals.length < count && waiting.isNotEmpty) {
      // Once they have all been met, they come as often as anybody else. Or a
      // long event would keep the guests of the rest of the year away.
      final seasonal = waiting
          .where((guest) => guest.eventId != null && !book.hasMet(guest.id))
          .toList();
      // Asked only during an event, so that events change no other night.
      final pool =
          seasonal.isNotEmpty && random.chance(Balance.eventGuestChance)
          ? seasonal
          : waiting;
      // Rarity first, so adding more common guests to the game does not make
      // the rare ones rarer.
      final rarity = random.pickWeighted(
        Rarity.values.where(
          (rarity) => pool.any((guest) => guest.rarity == rarity),
        ),
        (rarity) => rarityWeight(rarity, streak: streak),
      )!;
      final guest = random.pickWeighted(
        pool.where((guest) => guest.rarity == rarity),
        (guest) => book.hasMet(guest.id) ? 1 : Balance.newGuestWeight,
      )!;
      arrivals.add(guest);
      waiting.remove(guest);
    }
    return arrivals;
  }

  static int rarityWeight(Rarity rarity, {required int streak}) {
    final nights = streak.clamp(0, Balance.streakBonusLimit);
    return Balance.rarityWeights[rarity.index] *
        (100 + Balance.rarityStreakBonus[rarity.index] * nights);
  }
}
