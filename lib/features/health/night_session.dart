import 'package:ni_health/ni_health.dart';
import 'package:night_inn/domain/night/night.dart';

/// [night] as Health Connect keeps it, or null if there was no sleep in it.
///
/// Counts the same sleep as [Night.timeAsleep]. The times when the inn was
/// closed in between become breaks.
HealthSleepSession? sessionOf(Night night) {
  if (night.isOpen) return null;
  final earliest = night.plan.bedtime.subtract(Night.earlyBed);
  final latest = night.plan.wakeTime.add(Night.lateWake);
  final asleep = [
    for (final stretch in night.stretches)
      if ((
            start: stretch.from.isBefore(earliest) ? earliest : stretch.from,
            end: stretch.to!.isAfter(latest) ? latest : stretch.to!,
          )
          case final sleep when _isLongEnough(sleep.start, sleep.end))
        sleep,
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
