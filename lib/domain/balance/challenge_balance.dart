/// What a week that a group wins together pays. The server sets the targets,
/// see `private.nights_per_member()` in the migrations.
abstract final class ChallengeBalance {
  /// For each member who took part. About as much as one more good night.
  static const reward = 40;

  /// The most rewards for one week, which is one for each group that a user can
  /// be in. Without it, two friends could win with the same nights in one new
  /// group after another.
  ///
  /// It counts what is in the coin history of this phone. A backup holds no
  /// history, so whoever brings an inn back can collect the rewards of this
  /// week and the last one again, up to this limit each time.
  static const rewardsPerWeek = 3;
}
