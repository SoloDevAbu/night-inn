import 'package:ni_health/ni_health.dart';
import 'package:night_inn/domain/night/night.dart';

/// [night] as Health Connect keeps it, or null if there was no sleep in it.
///
/// Counts the same sleep as [Night.timeAsleep]. The times in between, such as
/// when the inn was closed, become breaks.
HealthSleepSession? sessionOf(Night night) {
  final asleep = [
    for (final OpenStretch(:from, :to) in night.asleep)
      if (_isLongEnough(from, to!)) (start: from, end: to),
  ];
  if (asleep.isEmpty) return null;
  return HealthSleepSession(
    id: night.id,
    start: asleep.first.start,
    end: asleep.last.end,
    startOffset: night.plan.bedtimeOffset,
    endOffset: night.plan.wakeOffset,
    awake: [
      for (var i = 1; i < asleep.length; i++)
        if (_isLongEnough(asleep[i - 1].end, asleep[i].start))
          (start: asleep[i - 1].end, end: asleep[i].start),
    ],
  );
}

/// Health Connect refuses times without a length, and only milliseconds reach
/// it.
bool _isLongEnough(DateTime start, DateTime end) =>
    end.millisecondsSinceEpoch > start.millisecondsSinceEpoch;
