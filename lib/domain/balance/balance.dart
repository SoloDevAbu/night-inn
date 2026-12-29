/// Every number that decides how generous or harsh the game is.
///
/// Models must not refuse a saved value because of a number in here. Otherwise
/// changing it would lock users out of their game.
abstract final class Balance {
  // Scoring a night, out of 100.
  static const punctualityPoints = 35;
  static const sleepPoints = 45;
  static const calmPoints = 20;
  static const onTimeGrace = Duration(minutes: 15);
  static const latestUsefulBedtime = Duration(hours: 2);

  /// Shares of the planned sleep, in percent, that earn no and all points.
  static const sleepShareForNone = 40;
  static const sleepShareForAll = 95;

  /// So that a wonderful night has one slip at most.
  static const calmPointsPerOpening = 8;

  /// A night with this many slips can be rough at best, or haunted.
  static const slipsForRough = 4;
  static const slipsForHaunted = 8;
  static const wonderfulScore = 85;
  static const goodScore = 65;
  static const roughScore = 40;

  // Guests. Rarity weights are per 1000.
  static const rarityWeights = [600, 250, 110, 33, 7];

  /// Percent added to each rarity weight for every night of the streak.
  static const rarityStreakBonus = [0, 2, 4, 6, 8];
  static const streakBonusLimit = 30;
  static const wonderfulGuests = 2;
  static const goodGuests = 1;
  static const roughGuestChance = 40;

  /// Guests that the user has not met yet come up this many times as often.
  static const newGuestWeight = 2;

  /// How often an arrival is a guest of the seasonal event whom the user has
  /// not met yet, in percent. There are only a few of them, and they would
  /// drown among the others.
  static const eventGuestChance = 35;

  // Coins.
  static const minimumNightCoins = 15;
  static const coinsPerStreakNight = 1;

  /// Paid on a good night for every level above the first of every open area.
  static const coinsPerUpgrade = 1;
  static const guestTips = [5, 10, 20, 40, 100];

  // Damage and repairs, in points out of 100.
  static const maxAreaDamage = 80;
  static const maxNightDamage = 20;
  static const firstAttackDamage = 8;
  static const extraDamagePerAttack = 2;
  static const freeRepairWonderful = 15;
  static const freeRepairGood = 10;

  // Streaks.
  static const nightsPerCandle = 7;
  static const maxCandles = 2;

  /// The most nights that one gap can count as missed. Keeps something for a
  /// user who comes back after a long break or whose clock was wrong.
  static const maxMissedNights = 3;
}
