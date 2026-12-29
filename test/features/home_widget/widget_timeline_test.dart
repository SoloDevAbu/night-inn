import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/local_time_zone.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/domain/time/wall_time.dart';
import 'package:night_inn/features/home_widget/home_widget_strings.dart';
import 'package:night_inn/features/home_widget/widget_timeline.dart';
import 'package:night_inn/game/inn/day_phase.dart';

import '../../game/inn/support.dart';

class _Fixed extends LocalTimeZone {
  const new(this.offset);
  final Duration offset;

  @override
  Duration offsetAt(DateTime utc) => offset;
}

/// Clocks go forward from 2:00 to 3:00 on 29 March 2026.
class _Berlin extends LocalTimeZone {
  const new();

  @override
  Duration offsetAt(DateTime utc) => utc.isBefore(DateTime.utc(2026, 3, 29, 1))
      ? const Duration(hours: 1)
      : const Duration(hours: 2);
}

const _india = _Fixed(Duration(hours: 5, minutes: 30));

void main() {
  final schedule = SleepSchedule.everyDay(
    SleepPlan(bedtime: WallTime(23, 0), wakeTime: WallTime(7, 0)),
  );
  final today = LocalDate(2026, 12, 28);

  DateTime at(int hour, [int minute = 0, int day = 0]) =>
      _india.instantOf(today.addDays(day), WallTime(hour, minute));

  List<WidgetMoment> plan(
    DateTime now, {
    SleepSchedule? schedule,
    Night? openNight,
    PlannedNight? lastSettled,
    Inn? inn,
    LocalTimeZone zone = _india,
    List<String> Function(LocalDate)? guestsOn,
    String? Function(LocalDate)? eventOn,
  }) => planWidget(
    now: now,
    zone: zone,
    inn: inn ?? innWith({}),
    schedule: schedule,
    openNight: openNight,
    lastSettled: lastSettled,
    guestsOn: guestsOn ?? (_) => ['a', 'b'],
    eventOn: eventOn,
  );

  WidgetMoment momentAt(List<WidgetMoment> moments, DateTime time) =>
      moments.lastWhere((moment) => !moment.from.isAfter(time));

  test('starts at or before now and goes from early to late', () {
    for (var hour = 0; hour < 24; hour++) {
      final now = at(hour, 13);
      final moments = plan(now, schedule: schedule);
      expect(moments.first.from.isAfter(now), isFalse);
      expect(moments[1].from.isAfter(now), isTrue);
      for (var i = 1; i < moments.length; i++) {
        expect(moments[i - 1].from.isBefore(moments[i].from), isTrue);
      }
    }
  });

  test('follows the sky without a bedtime', () {
    final moments = plan(at(16));
    expect(
      [for (final moment in moments.take(5)) (moment.from, moment.phase)],
      [
        (at(8), DayPhase.day),
        (at(18), DayPhase.dusk),
        (at(21), DayPhase.night),
        (at(5, 0, 1), DayPhase.dawn),
        (at(8, 0, 1), DayPhase.day),
      ],
    );
    expect(moments.first.message, HomeWidgetStrings.guests(2));
  });

  test('reminds of bedtime on every night ahead', () {
    final moments = plan(at(16), schedule: schedule);
    for (var day = 0; day < 6; day++) {
      String message(int hour, int minute, [int later = 0]) =>
          momentAt(moments, at(hour, minute, day + later)).message;
      expect(message(21, 59), HomeWidgetStrings.guests(2));
      expect(message(22, 0), HomeWidgetStrings.bedtimeSoon);
      expect(message(23, 0), HomeWidgetStrings.bedtime);
      expect(message(6, 59, 1), HomeWidgetStrings.bedtime);
      expect(message(7, 0, 1), HomeWidgetStrings.guests(2));
    }
  });

  test('an open night sleeps until the wake time, then says good morning', () {
    final tonight = schedule.nightOf(today, _india);
    final moments = plan(
      at(22, 30),
      schedule: schedule,
      openNight: Night.open(id: 'n', plan: tonight, at: at(22, 30)),
    );
    expect(moments.first.message, HomeWidgetStrings.asleep);
    expect(momentAt(moments, at(6, 59, 1)).message, HomeWidgetStrings.asleep);
    expect(momentAt(moments, at(7, 0, 1)).message, HomeWidgetStrings.morning);
    expect(
      momentAt(moments, at(11, 0, 1)).message,
      HomeWidgetStrings.guests(2),
    );
    expect(momentAt(moments, at(23, 0, 1)).message, HomeWidgetStrings.bedtime);
  });

  test('a night opened under a wrong clock does not count', () {
    final far = schedule.nightOf(today.addDays(300), _india);
    final moments = plan(
      at(16),
      openNight: Night.open(id: 'n', plan: far, at: far.bedtime),
    );
    expect(moments.first.message, HomeWidgetStrings.guests(2));
  });

  test('a settled night does not call to bed again', () {
    final lastNight = schedule.nightOf(today.addDays(-1), _india);
    expect(
      plan(at(6), schedule: schedule).first.message,
      HomeWidgetStrings.bedtime,
    );
    expect(
      plan(at(6), schedule: schedule, lastSettled: lastNight).first.message,
      HomeWidgetStrings.guests(2),
    );
  });

  test('names the most damaged room, but not for a scratch', () {
    final hurt = innWith({AreaId.lobby: 30, AreaId.kitchen: 60});
    expect(
      plan(at(16), inn: hurt).first.message,
      HomeWidgetStrings.damaged(AreaId.kitchen),
    );
    expect(
      plan(at(16), inn: innWith({AreaId.lobby: 10})).first.message,
      HomeWidgetStrings.guests(2),
    );
  });

  test('guests change at midnight, and stay from tomorrow on', () {
    final moments = plan(at(16), guestsOn: (date) => ['$date']);
    final tomorrow = today.addDays(1);
    expect(momentAt(moments, at(23, 59)).guestIds, ['$today']);
    expect(momentAt(moments, at(0, 0, 1)).guestIds, ['$tomorrow']);
    expect(moments.last.guestIds, ['$tomorrow']);
    expect({
      for (final m in moments) (m.phase, m.guestIds.single),
    }, hasLength(lessThanOrEqualTo(8)));
  });

  test('ends after a week with the innkeeper waiting by day', () {
    final last = plan(at(16), schedule: schedule).last;
    expect(last.from, at(8, 0, 7));
    expect(last.phase, DayPhase.day);
    expect(last.message, HomeWidgetStrings.away);
  });

  test('keeps to the wall clock when the clocks change', () {
    final moments = plan(DateTime.utc(2026, 3, 28, 12), zone: const _Berlin());
    expect(
      moments.map((moment) => moment.from),
      containsAllInOrder([
        DateTime.utc(2026, 3, 28, 17),
        DateTime.utc(2026, 3, 28, 20),
        DateTime.utc(2026, 3, 29, 3),
        DateTime.utc(2026, 3, 29, 6),
        DateTime.utc(2026, 3, 29, 16),
      ]),
    );
  });

  test('festivals start and end at midnight, also days ahead', () {
    final moments = plan(
      at(16),
      eventOn: (date) => date == today.addDays(3) ? 'fair' : null,
    );
    expect(momentAt(moments, at(23, 59, 2)).eventId, isNull);
    expect(momentAt(moments, at(0, 0, 3)).eventId, 'fair');
    expect(momentAt(moments, at(23, 59, 3)).eventId, 'fair');
    expect(momentAt(moments, at(0, 0, 4)).eventId, isNull);
  });
}
