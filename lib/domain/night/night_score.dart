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
  });

  /// Scores a night after the inn has closed.
  factory of(Night night) {
    if (night.isOpen) throw StateError('The night is not over');
    return NightScore(
      punctuality: _punctuality(night.openedAt.difference(night.plan.bedtime)),
      sleep: _sleep(night.timeAsleep, night.plan.length),
      calm: _atLeastZero(
        Balance.calmPoints - night.slips * Balance.calmPointsPerOpening,
      ),
    );
  }

  final int punctuality;
  final int sleep;
  final int calm;

  /// From 0 to 100.
  int get total => punctuality + sleep + calm;
  NightGrade get grade => NightGrade.of(total);

  @override
  List<Object?> get props => [punctuality, sleep, calm];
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
