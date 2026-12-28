import 'dart:math';

import 'package:night_inn/domain/balance/balance.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night_score.dart';

abstract final class CoinRules {
  /// What a night pays. Even the worst one pays a little.
  static int forNight({
    required NightScore score,
    required int streak,
    required Iterable<Guest> arrivals,
    required Inn inn,
  }) {
    final tips = arrivals.fold(
      0,
      (total, guest) => total + Balance.guestTips[guest.rarity.index],
    );
    final streakCoins = score.grade.isGood
        ? min(streak, Balance.streakBonusLimit) * Balance.coinsPerStreakNight
        : 0;
    final comfortCoins = score.grade.isGood ? comfort(inn) : 0;
    return max(Balance.minimumNightCoins, score.total ~/ 2) +
        streakCoins +
        comfortCoins +
        tips;
  }

  /// What guests add on a good night because the rooms of [inn] are upgraded.
  static int comfort(Inn inn) => inn.areas.values.fold(
    0,
    (total, area) => total + (area.level - 1) * Balance.coinsPerUpgrade,
  );
}
