import 'dart:math';

import 'package:night_inn/domain/balance/balance.dart';
import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';

/// Good nights in a row, with a forgiving rule.
///
/// A good night adds one. A rough night changes nothing. A haunted or missed
/// night burns a spare candle, and without one the streak is halved. Once
/// started, a streak never falls below one. Every seventh night in a row earns
/// a candle.
final class Streak extends Value {
  new({this.current = 0, this.best = 0, this.candles = 0, this.lastNight}) {
    RangeError.checkValueInInterval(current, 0, best, 'current');
    RangeError.checkNotNegative(candles, 'candles');
  }

  final int current;
  final int best;
  final int candles;

  /// The last night that was counted.
  final PlannedNight? lastNight;

  /// Whether [night] is already part of this streak, or too old to count.
  bool includes(PlannedNight night) =>
      lastNight != null &&
      !night.wakeTime.isAfter(lastNight!.wakeTime) &&
      !lastNight!.isFromWrongClock(night.wakeTime);

  /// Counts a finished night, and any nights missed before it. Nights must be
  /// counted in order. One that is already included changes nothing.
  Streak record(PlannedNight night, NightGrade grade) {
    if (includes(night)) return this;
    final before = asOf(night);
    // After a flight west, the same date comes twice. It is one more night of
    // sleep, but not one more day. The date also goes back when a wrong clock
    // is corrected.
    final isRepeat = lastNight != null && night.date <= lastNight!.date;
    final after = switch (grade) {
      _ when isRepeat => before,
      NightGrade.wonderful || NightGrade.good => before._extend(),
      NightGrade.rough => before,
      NightGrade.haunted => before._miss(),
    };
    return after._copy(lastNight: night);
  }

  /// Skips a night that went wrong through no fault of the user, such as one
  /// lost to a wrong clock. It counts neither way.
  ///
  /// [night] is the one that really passed, taken from the schedule with the
  /// right time. Never the plan of a discarded night, which lies in the future.
  Streak excuse(PlannedNight night) =>
      includes(night) ? this : asOf(night)._copy(lastNight: night);

  /// Goes on from [settled], a night from the history, if it is later than
  /// [lastNight].
  ///
  /// A night that was settled while the phone's clock was behind moves
  /// [lastNight] back. Without this, every night in between would then count as
  /// missed, although they are all in the history.
  Streak resumedFrom(PlannedNight settled) =>
      lastNight != null && settled.wakeTime.isAfter(lastNight!.wakeTime)
      ? _copy(lastNight: settled)
      : this;

  /// What is left of the streak when [upcoming] is the next night: the nights
  /// between it and [lastNight] were missed.
  Streak asOf(PlannedNight upcoming) {
    final last = lastNight;
    if (last == null) return this;
    // A flight east can skip a date. The hours that passed show that there was
    // no night to miss.
    final missed = min(
      upcoming.date.daysSince(last.date) - 1,
      upcoming.bedtime.difference(last.wakeTime).inDays,
    );
    var streak = this;
    for (var i = 0; i < min(missed, Balance.maxMissedNights); i++) {
      streak = streak._miss();
    }
    return streak;
  }

  Streak _extend() {
    final next = current + 1;
    final earnsCandle =
        next % Balance.nightsPerCandle == 0 && candles < Balance.maxCandles;
    return _copy(
      current: next,
      best: max(best, next),
      candles: candles + (earnsCandle ? 1 : 0),
    );
  }

  Streak _miss() {
    if (current == 0) return this;
    if (candles > 0) return _copy(candles: candles - 1);
    return _copy(current: max(1, current ~/ 2));
  }

  Streak _copy({
    int? current,
    int? best,
    int? candles,
    PlannedNight? lastNight,
  }) => Streak(
    current: current ?? this.current,
    best: best ?? this.best,
    candles: candles ?? this.candles,
    lastNight: lastNight ?? this.lastNight,
  );

  @override
  List<Object?> get props => [current, best, candles, lastNight];
}
