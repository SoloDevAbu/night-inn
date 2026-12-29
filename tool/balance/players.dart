import 'package:night_inn/domain/core/seeded_random.dart';

/// One evening as a player lives it.
typedef Evening = ({
  /// In minutes after bedtime. Below zero for early.
  int late,

  /// How long before the planned wake time they get up, in minutes.
  int early,

  /// How often they open a blocked app.
  int slips,

  /// How many minutes they spend in their apps after an emergency unlock. Null
  /// if they do not unlock.
  int? scrolls,
});

/// A kind of player. The numbers are guesses about people, not measurements.
enum PlayerKind {
  /// Goes to bed on time nearly always.
  steady('Goes to bed on time', chores: 80),

  /// Means well, is often a bit late, and slips now and then.
  typical('Mostly on time', chores: 50),

  /// Sleeps like [typical], but opens the inn only every other night.
  casual('Every other night', chores: 30),

  /// Starts as [scroller] and is as good as [steady] after a month.
  improver('Learns to sleep', chores: 50),

  /// Late nearly every night, with one app after the other.
  scroller('Scrolls at night', chores: 30),

  /// Opens the inn on time, unlocks the apps and scrolls for hours.
  unlocker('Unlocks and scrolls', chores: 30),

  /// Sleeps like [steady] and has everything else that brings coins: friends
  /// who send guests every day, three groups that win every week, and Plus.
  social('On time, with friends', chores: 100);

  new(this.label, {required this.chores});

  final String label;

  /// How often they do a daytime quest, in percent.
  final int chores;

  /// Null if they do not open the inn on that [day].
  Evening? evening(int day, SeededRandom random) => switch (this) {
    steady || social => _steady(random),
    typical => random.chance(5) ? null : _typical(random),
    casual => random.chance(50) ? null : _typical(random),
    // Every night a little more often like the one they want to be.
    improver =>
      random.chance((day * 100 ~/ 30).clamp(0, 95))
          ? _steady(random)
          : _scroller(random),
    scroller => random.chance(10) ? null : _scroller(random),
    unlocker => (
      late: 0,
      early: 0,
      slips: 0,
      scrolls: 240 + random.nextInt(180),
    ),
  };
}

Evening _steady(SeededRandom random) => (
  late: random.chance(90) ? random.nextInt(25) - 15 : random.nextInt(90),
  early: random.nextInt(30),
  slips: random.chance(8) ? 1 : 0,
  scrolls: null,
);

Evening _typical(SeededRandom random) => (
  late: random.chance(55) ? random.nextInt(25) - 10 : random.nextInt(120),
  early: random.nextInt(60),
  slips: random.chance(35) ? 1 + random.nextInt(5) : 0,
  // Somebody really needed their phone.
  scrolls: random.chance(3) ? random.nextInt(30) : null,
);

Evening _scroller(SeededRandom random) => (
  late: 30 + random.nextInt(150),
  early: random.nextInt(60),
  slips: 2 + random.nextInt(10),
  scrolls: null,
);
