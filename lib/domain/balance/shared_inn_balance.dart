import 'package:night_inn/domain/balance/balance.dart';
import 'package:night_inn/domain/economy/coin_rules.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night_score.dart';

/// What a night does to an inn.
typedef NightEffect = ({int earned, int mended, int broken});

/// What two partners get for their nights in the inn they share. It comes on
/// top of what the night did at home, so it is less.
abstract final class SharedInnBalance {
  /// What a night of one partner does to the shared [inn]. The server allows
  /// at most 100 coins and 40 damage.
  static NightEffect night(NightGrade grade, Inn inn) => switch (grade) {
    NightGrade.wonderful => (
      earned: 25 + CoinRules.comfort(inn),
      mended: Balance.freeRepairWonderful,
      broken: 0,
    ),
    NightGrade.good => (
      earned: 15 + CoinRules.comfort(inn),
      mended: Balance.freeRepairGood,
      broken: 0,
    ),
    NightGrade.rough => (earned: 5, mended: 0, broken: 5),
    NightGrade.haunted => (earned: 5, mended: 0, broken: 10),
  };

  /// How many coins a partner can put into the shared purse at once.
  static const gifts = [25, 100, 250];
}
