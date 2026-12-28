import 'package:night_inn/domain/core/utc.dart';
import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/local_time_zone.dart';
import 'package:night_inn/domain/time/wall_time.dart';

/// Why a bedtime and wake time cannot be used together.
enum SleepPlanProblem { tooShort, tooLong }

/// Bedtime and wake time for one evening, as wall-clock times.
final class SleepPlan extends Value {
  new({required this.bedtime, required this.wakeTime}) {
    if (check(bedtime: bedtime, wakeTime: wakeTime) case final problem?) {
      throw ArgumentError('Not a usable night: ${problem.name}');
    }
  }

  static const shortest = Duration(hours: 3);
  static const longest = Duration(hours: 14);

  /// Returns what is wrong with a choice before it is saved, or null.
  static SleepPlanProblem? check({
    required WallTime bedtime,
    required WallTime wakeTime,
  }) {
    final length = bedtime.until(wakeTime);
    if (length < shortest) return SleepPlanProblem.tooShort;
    if (length > longest) return SleepPlanProblem.tooLong;
    return null;
  }

  final WallTime bedtime;
  final WallTime wakeTime;

  @override
  List<Object?> get props => [bedtime, wakeTime];
}

/// One night of the schedule, pinned to real instants.
final class PlannedNight extends Value {
  new({
    required this.date,
    required DateTime bedtime,
    required DateTime wakeTime,
    required this.bedtimeOffset,
    required this.wakeOffset,
  }) : bedtime = requireUtc(bedtime, 'bedtime'),
       wakeTime = requireUtc(wakeTime, 'wakeTime') {
    if (!wakeTime.isAfter(bedtime)) {
      throw ArgumentError('A night must end after it starts');
    }
  }

  /// The day whose evening the night belongs to, even if bedtime is after
  /// midnight.
  final LocalDate date;
  final DateTime bedtime;
  final DateTime wakeTime;

  /// How far local time was ahead of UTC. Kept because a later flight or a
  /// change of zone would make the night's local times impossible to find. The
  /// two differ on a night when the clocks change.
  final Duration bedtimeOffset;
  final Duration wakeOffset;

  WallTime get localBedtime => _wallTime(bedtime, bedtimeOffset);
  WallTime get localWakeTime => _wallTime(wakeTime, wakeOffset);

  static WallTime _wallTime(DateTime utc, Duration offset) {
    final local = utc.add(offset);
    return WallTime(local.hour, local.minute);
  }

  Duration get length => wakeTime.difference(bedtime);

  /// Whether this night, which is over, lies so far after [now] that the
  /// phone's clock must have been wrong at the time. Such a night must not
  /// block every real night until its date comes round.
  bool isFromWrongClock(DateTime now) =>
      wakeTime.difference(now) > const Duration(days: 2);

  @override
  List<Object?> get props => [
    date,
    bedtime,
    wakeTime,
    bedtimeOffset,
    wakeOffset,
  ];
}

/// Bedtime and wake time for each day of the week.
final class SleepSchedule extends Value {
  /// [plans] has one entry for each day from [DateTime.monday] to
  /// [DateTime.sunday], keyed by the evening that the night belongs to.
  new(Map<int, SleepPlan> plans) : plans = Map.unmodifiable(plans) {
    for (var day = DateTime.monday; day <= DateTime.sunday; day++) {
      if (!plans.containsKey(day)) throw ArgumentError('No plan for day $day');
    }
    if (plans.length != 7) throw ArgumentError('Not a weekday in $plans');
  }

  factory everyDay(SleepPlan plan) => SleepSchedule({
    for (var day = DateTime.monday; day <= DateTime.sunday; day++) day: plan,
  });

  final Map<int, SleepPlan> plans;

  SleepSchedule withPlan(int weekday, SleepPlan plan) =>
      SleepSchedule({...plans, weekday: plan});

  /// The night of [date]. A bedtime before noon falls on the next morning, so
  /// 00:30 on Friday's plan is half an hour after Friday ends.
  PlannedNight nightOf(LocalDate date, LocalTimeZone zone) {
    final plan = plans[date.weekday]!;
    final bedDate = plan.bedtime.hour < 12 ? date.addDays(1) : date;
    final crossesMidnight =
        plan.wakeTime.minutesSinceMidnight <= plan.bedtime.minutesSinceMidnight;
    final bedtime = zone.instantOf(bedDate, plan.bedtime);
    final wakeTime = zone.instantOf(
      crossesMidnight ? bedDate.addDays(1) : bedDate,
      plan.wakeTime,
    );
    return PlannedNight(
      date: date,
      bedtime: bedtime,
      wakeTime: wakeTime,
      bedtimeOffset: zone.offsetAt(bedtime),
      wakeOffset: zone.offsetAt(wakeTime),
    );
  }

  /// The night that is under way at [now], or else the next one.
  ///
  /// [lastSettled] is the last night that already paid out, if any. Its date is
  /// not offered again until its wake time has passed. After a flight west the
  /// same date can then come round a second time as a new night.
  PlannedNight currentOrNext(
    DateTime now,
    LocalTimeZone zone, {
    PlannedNight? lastSettled,
  }) {
    final today = zone.dateAt(now);
    for (var days = -2; ; days++) {
      final night = nightOf(today.addDays(days), zone);
      if (!night.wakeTime.isAfter(now)) continue;
      if (lastSettled != null && !lastSettled.isFromWrongClock(now)) {
        if (!night.wakeTime.isAfter(lastSettled.wakeTime)) continue;
        if (night.date == lastSettled.date &&
            night.bedtime.isBefore(lastSettled.wakeTime)) {
          continue;
        }
      }
      return night;
    }
  }

  @override
  List<Object?> get props => [plans];
}
