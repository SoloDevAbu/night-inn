/// What a week that a group wins together pays. The server sets the targets,
/// see `private.nights_per_member()` in the migrations.
abstract final class ChallengeBalance {
  /// For each member who took part. About as much as one more good night.
  static const reward = 40;
}
