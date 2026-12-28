import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/local_time_zone.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/domain/time/wall_time.dart';

/// A zone with a fixed offset, or with one change of offset at an instant.
final class TestZone extends LocalTimeZone {
  const new(this.hours) : changesAt = null, laterHours = hours;

  const new changing(
    this.hours, {
    required DateTime this.changesAt,
    required this.laterHours,
  });

  /// New York in 2026, around each clock change.
  static final springForward = TestZone.changing(
    -5,
    changesAt: DateTime.utc(2026, 3, 8, 7),
    laterHours: -4,
  );
  static final fallBack = TestZone.changing(
    -4,
    changesAt: DateTime.utc(2026, 11, 1, 6),
    laterHours: -5,
  );

  final num hours;
  final DateTime? changesAt;
  final num laterHours;

  @override
  Duration offsetAt(DateTime utc) {
    final changed = changesAt != null && !utc.isBefore(changesAt!);
    return Duration(minutes: ((changed ? laterHours : hours) * 60).round());
  }
}

const utcZone = TestZone(0);

/// 23:00 to 07:00.
final usualPlan = SleepPlan(bedtime: WallTime(23, 0), wakeTime: WallTime(7, 0));

/// The usual night of 1 June 2026, or [days] after it.
PlannedNight plannedNight([int days = 0]) =>
    SleepSchedule.everyDay(usualPlan)
        .nightOf(LocalDate(2026, 6, 1).addDays(days), utcZone);

/// A finished night. By default it is perfect.
Night finishedNight({
  PlannedNight? plan,
  Duration late = Duration.zero,
  Duration? asleep,
  int slips = 0,
}) {
  final planned = plan ?? plannedNight();
  final openedAt = planned.bedtime.add(late);
  var night = Night(
    id: 'night-${planned.date}',
    plan: planned,
    openedAt: openedAt,
  );
  for (var i = 0; i < slips; i++) {
    night = night.withEvent(
      BlockedAppOpened(openedAt.add(Duration(minutes: 5 * (i + 1)))),
    );
  }
  return night.close(asleep == null ? planned.wakeTime : openedAt.add(asleep));
}

Inn newInn({int seed = 7}) => Inn.fresh(id: 'inn', name: 'Inn', seed: seed);

/// 60 guests: 12 of each rarity, some of whom need an area or an event.
final List<Guest> catalog = [
  for (final rarity in Rarity.values)
    for (var i = 0; i < 12; i++)
      Guest(
        id: '${rarity.name}-$i',
        name: 'Guest $i',
        story: 'A story.',
        rarity: rarity,
        area: i == 0 ? AreaId.tower : null,
        eventId: i == 1 ? 'harvest' : null,
      ),
];
