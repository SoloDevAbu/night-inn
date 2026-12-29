/// What a week that a group wins together pays. The server sets the targets,
/// see `private.nights_per_member()` in the migrations.
abstract final class ChallengeBalance {
  /// For each member who took part. Less than one more good night.
  static const reward = 40;

  /// The most rewards for one week, which is one for each group that a user can
  /// be in. Without it, two friends could win with the same nights in one new
  /// group after another.
  ///
  /// It counts what is in the coin history of this phone, which remembers
  /// rewards when an inn is brought back. A new phone does not know of any, so
  /// there the rewards of this week and the last one can be collected again.
  static const rewardsPerWeek = 3;

  /// With this much time in the chosen apps after an emergency unlock, a night
  /// was not a calm one. Long enough for what the unlock is there for.
  static const restlessTime = Duration(minutes: 30);
}
