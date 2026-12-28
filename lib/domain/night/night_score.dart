import 'dart:math';

import 'package:night_inn/domain/balance/balance.dart';
import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/night/night.dart';

/// From worst to best. Stored by name, so do not rename.
enum NightGrade {
  haunted,
  rough,
  good,
  wonderful;

  factory of(int score) => switch (score) {
    >= Balance.wonderfulScore => wonderful,
    >= Balance.goodScore => good,
    >= Balance.roughScore => rough,
    _ => haunted,
  };

  bool get isGood => index >= good.index;
}

/// How well one night went.
final class NightScore extends Value {
  const new({
    required this.punctuality,
    required this.sleep,
    required this.calm,
    required this.slips,
  });

  /// Scores a night after the inn has closed.
  factory of(Night night) {
    if (night.isOpen) throw StateError('The night is not over');
    return NightScore(
      punctuality: _punctuality(night.lateness),
      sleep: _sleep(night.timeAsleep, night.plan.length),
      calm: _atLeastZero(
        Balance.calmPoints - night.slips * Balance.calmPointsPerOpening,
      ),
      slips: night.slips,
    );
  }

  final int punctuality;
  final int sleep;
  final int calm;
  final int slips;

  /// From 0 to 100. Scrolling through the night cannot be made up for by
  /// opening the inn on time.
  int get total => min(punctuality + sleep + calm, switch (slips) {
    >= Balance.slipsForHaunted => Balance.roughScore - 1,
    >= Balance.slipsForRough => Balance.goodScore - 1,
    _ => 100,
  });
  NightGrade get grade => NightGrade.of(total);

  @override
  List<Object?> get props => [punctuality, sleep, calm, slips];
}

int _punctuality(Duration late) {
  if (late <= Balance.onTimeGrace) return Balance.punctualityPoints;
  final left = Balance.latestUsefulBedtime - late;
  final range = Balance.latestUsefulBedtime - Balance.onTimeGrace;
  return _atLeastZero(
    Balance.punctualityPoints * left.inSeconds ~/ range.inSeconds,
  );
}

int _sleep(Duration asleep, Duration planned) {
  final share = asleep.inSeconds * 100 ~/ planned.inSeconds;
  if (share >= Balance.sleepShareForAll) return Balance.sleepPoints;
  const range = Balance.sleepShareForAll - Balance.sleepShareForNone;
  return _atLeastZero(
    Balance.sleepPoints * (share - Balance.sleepShareForNone) ~/ range,
  );
}

int _atLeastZero(int points) => points < 0 ? 0 : points;
