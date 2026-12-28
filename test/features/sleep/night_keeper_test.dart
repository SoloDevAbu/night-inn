import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ni_alarm/ni_alarm.dart' as alarm;
import 'package:ni_alarm/ni_alarm_fake.dart';
import 'package:ni_sounds/ni_sounds.dart';
import 'package:ni_sounds/ni_sounds_fake.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/night/night_repository.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/streak/streak.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/domain/time/wall_time.dart';
import 'package:night_inn/features/alarm/alarm.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/sleep/sleep.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

import '../../data/support.dart';
import '../../domain/support.dart';
import 'support.dart';

DateTime june(int day, int hour, [int minute = 0]) =>
    DateTime.utc(2026, 6, day, hour, minute);

void main() {
  late TestClock clock;
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    clock = TestClock();
  });

  /// Waits until the keeper has handled what the alarm said.
  Future<void> catchUp(NightKeeper keeper) async {
    await pumpEventQueue();
    await keeper.tend();
  }

  /// Starts the keeper, waits for its first look.
  Future<NightKeeper> start(ProviderContainer container) async {
    // Listens like the app does, because a provider without listeners rests.
    final keeper = container.listen(nightKeeperProvider, (_, _) {}).read();
    await catchUp(keeper);
    return keeper;
  }

  /// Where the keeper sent the user, without a screen to show it.
  String sentTo(ProviderContainer container) =>
      container.read(routerProvider).routeInformationProvider.value.uri.path;

  group('opening', () {
    test('saves tonight with its plan', () async {
      final container = await sleepContainer(clock, schedule: usualSchedule);
      final keeper = await start(container);
      final night = await keeper.open();

      expect(night.plan, plannedNight());
      expect(night.openedAt, june(1, 22));
      expect(await container.savedNight(night.id), night);
    });

    test('twice at once opens one night', () async {
      final container = await sleepContainer(clock, schedule: usualSchedule);
      final keeper = await start(container);
      final nights = await Future.wait([keeper.open(), keeper.open()]);
      expect(nights.first, nights.last);
    });

    test('after midnight still counts for the evening before', () async {
      final container = await sleepContainer(clock, schedule: usualSchedule);
      final keeper = await start(container);
      clock.now = june(2, 1, 30);
      final night = await keeper.open();
      expect(night.plan, plannedNight());
      expect(night.lateness, const Duration(hours: 2, minutes: 30));
    });

    test('ends a forgotten night first', () async {
      final container = await sleepContainer(
        clock,
        schedule: usualSchedule,
        night: openNight(),
      );
      final keeper = await start(container);
      clock.now = june(2, 22);
      final night = await keeper.open();

      expect(night.plan, plannedNight(1));
      expect((await container.savedNight('night'))!.closedAt, june(2, 7));
    });

    test('without a schedule fails, and the next job still runs', () async {
      final container = await sleepContainer(clock);
      final keeper = await start(container);
      await expectLater(keeper.open(), throwsStateError);
      await container.read(scheduleRepositoryProvider).save(usualSchedule);
      expect((await keeper.open()).isOpen, isTrue);
    });

    test('uses the wall clock of where the phone is', () async {
      final container = await sleepContainer(
        clock,
        schedule: usualSchedule,
        zone: const TestZone(5.5),
      );
      final keeper = await start(container);
      clock.now = june(1, 17);
      expect((await keeper.open()).plan.bedtime, june(1, 17, 30));
    });
  });

  group('closing', () {
    test('in the morning ends the night and shows how it went', () async {
      final container = await sleepContainer(
        clock,
        schedule: usualSchedule,
        night: openNight(),
      );
      final keeper = await start(container);
      clock.now = june(2, 6, 45);
      await keeper.close('night');

      final night = (await container.savedNight('night'))!;
      expect(night.timeAsleep, const Duration(hours: 7, minutes: 45));
      expect(NightScore.of(night).grade, NightGrade.wonderful);
      expect(sentTo(container), '/morning/night');
    });

    test('too soon can be made up for', () async {
      final container = await sleepContainer(
        clock,
        schedule: usualSchedule,
        night: openNight(),
      );
      final keeper = await start(container);
      clock.now = june(2, 3);
      await keeper.close('night');
      expect(sentTo(container), '/night');
      expect((await container.savedNight('night'))!.isOpen, isFalse);

      clock.now = june(2, 3, 20);
      final reopened = await keeper.open();
      expect(reopened.id, 'night');
      expect(reopened.stretches, hasLength(2));
    });

    test('twice keeps the first time', () async {
      final container = await sleepContainer(
        clock,
        schedule: usualSchedule,
        night: openNight(),
      );
      final keeper = await start(container);
      clock.now = june(2, 7);
      await keeper.close('night');
      clock.now = june(2, 8);
      await keeper.close('night');
      expect((await container.savedNight('night'))!.closedAt, june(2, 7));
    });

    test('a night that is gone does nothing', () async {
      final container = await sleepContainer(clock, schedule: usualSchedule);
      final keeper = await start(container);
      await keeper.close('no such night');
      expect(sentTo(container), '/');
    });

    test('hours after waking counts the planned wake time', () async {
      final container = await sleepContainer(
        clock,
        schedule: usualSchedule,
        night: openNight(),
      );
      final keeper = await start(container);
      clock.now = june(2, 12);
      await keeper.close('night');
      expect((await container.savedNight('night'))!.closedAt, june(2, 7));
    });
  });

  group('the rain stops', () {
    Future<ProviderContainer> asleepToRain() async {
      final container = await sleepContainer(
        clock,
        schedule: usualSchedule,
        night: openNight(),
      );
      await container.read(ambientPlayerProvider).play(
        {AmbientSound.rain: 1},
        notice: AmbientNotice(
          title: 'Rain',
          message: 'Drip',
          actionLabel: 'Stop',
        ),
      );
      return container;
    }

    Future<AmbientState> sound(ProviderContainer container) async =>
        (await container.read(ambientPlayerProvider).statuses().first).state;

    test('when the inn closes', () async {
      final container = await asleepToRain();
      final keeper = await start(container);
      expect(await sound(container), AmbientState.playing);
      clock.now = june(2, 7);
      await keeper.close('night');
      expect(await sound(container), AmbientState.stopped);
    });

    test('when a forgotten night ends', () async {
      final container = await asleepToRain();
      clock.now = june(2, 12);
      await start(container);
      expect(await sound(container), AmbientState.stopped);
    });
  });

  group('after a restart', () {
    test('goes on with the open night', () async {
      clock.now = june(2, 2);
      final container = await sleepContainer(
        clock,
        schedule: usualSchedule,
        night: openNight(),
      );
      await start(container);
      expect(sentTo(container), '/night');
      expect((await container.savedNight('night'))!.isOpen, isTrue);
    });

    test('finds the night in the file of the database', () async {
      final folder = tempFolder();
      final file = File('${folder.path}/inn.sqlite');
      final first = AppDatabase.open(file);
      await NightRepository(first).open(openNight());
      await first.close();

      clock.now = june(2, 2);
      final second = AppDatabase.open(file);
      addTearDown(second.close);
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final container = ProviderContainer(
        overrides: [
          settingsStoreProvider.overrideWithValue(await SettingsStore.open()),
          databaseProvider.overrideWithValue(second),
          clockProvider.overrideWithValue(clock.call),
          timeZoneProvider.overrideWithValue(utcZone),
          ambientPlayerProvider.overrideWithValue(
            FakeAmbientPlayer(now: clock.call),
          ),
          gentleAlarmProvider.overrideWithValue(
            FakeGentleAlarm(now: clock.call),
          ),
          routerProvider.overrideWithValue(GoRouter(routes: sleepRoutes)),
        ],
      );
      addTearDown(container.dispose);
      await start(container);
      expect(sentTo(container), '/night');

      clock.now = june(2, 7);
      await container.read(nightKeeperProvider).close('night');
      expect(
        (await container.savedNight('night'))!.timeAsleep,
        const Duration(hours: 8),
      );
    });

    test('ends a night that is long over', () async {
      clock.now = june(2, 11);
      final container = await sleepContainer(
        clock,
        schedule: usualSchedule,
        night: openNight(),
      );
      await start(container);
      expect((await container.savedNight('night'))!.closedAt, june(2, 7));
      expect(sentTo(container), '/morning/night');
    });

    test('stays home if the inn is closed', () async {
      final container = await sleepContainer(clock, schedule: usualSchedule);
      await start(container);
      expect(sentTo(container), '/');
    });
  });

  group('the alarm', () {
    Future<FakeGentleAlarm> setAlarm(
      ProviderContainer container, {
      String nightId = 'night',
      DateTime? ringsAt,
    }) async {
      final fake = container.read(gentleAlarmProvider) as FakeGentleAlarm
        ..toInstant = (_) => ringsAt ?? june(2, 7);
      await fake.schedule(
        alarm.AlarmPlan(
          nightId: nightId,
          wakeAt: alarm.WallTime(2026, 6, 2, 7, 0),
          text: alarm.AlarmText(
            title: 'Wake up',
            stopLabel: 'Stop',
            snoozeLabel: 'Snooze',
          ),
        ),
      );
      return fake;
    }

    Future<ProviderContainer> sleeping() =>
        sleepContainer(clock, schedule: usualSchedule, night: openNight());

    test('ends the night when it is stopped', () async {
      final container = await sleeping();
      final fake = await setAlarm(container);
      final keeper = await start(container);
      clock.now = june(2, 7, 3);
      await fake.stop();
      await catchUp(keeper);

      expect((await container.savedNight('night'))!.closedAt, june(2, 7, 3));
      expect(sentTo(container), '/morning/night');
    });

    test('ends the night at that time if the app opens later', () async {
      final container = await sleeping();
      final fake = await setAlarm(container);
      clock.now = june(2, 7, 3);
      await fake.stop();
      clock.now = june(2, 9);
      await start(container);

      expect((await container.savedNight('night'))!.closedAt, june(2, 7, 3));
      expect(sentTo(container), '/morning/night');
    });

    test('changes nothing while it rings or is snoozed', () async {
      final container = await sleeping();
      final fake = await setAlarm(container);
      final keeper = await start(container);
      clock.now = june(2, 7);
      fake.tick();
      expect(await fake.snooze(), isTrue);
      await catchUp(keeper);
      expect((await container.savedNight('night'))!.isOpen, isTrue);
    });

    test('leaves the night open if nobody answers', () async {
      final container = await sleeping();
      final fake = await setAlarm(container);
      final keeper = await start(container);
      clock.now = june(2, 8);
      fake.tick();
      await catchUp(keeper);
      expect((await container.savedNight('night'))!.isOpen, isTrue);
    });

    group('after a flight west', () {
      // Seven in the morning there is long after the night would be forgotten.
      final ringsAt = june(2, 13);

      Future<bool> isOpen(ProviderContainer container) async =>
          (await container.savedNight('night'))!.isOpen;

      test('lets the user sleep until it rings', () async {
        final container = await sleeping();
        final fake = await setAlarm(container, ringsAt: ringsAt);
        clock.now = june(2, 12);
        final keeper = await start(container);
        expect(await isOpen(container), isTrue);
        expect(sentTo(container), '/night');

        clock.now = june(2, 13, 1);
        fake.tick();
        await catchUp(keeper);
        expect(await isOpen(container), isTrue);
        await fake.snooze();
        clock.now = june(2, 13, 5);
        await catchUp(keeper);
        expect(await isOpen(container), isTrue);

        await fake.stop();
        await catchUp(keeper);
        expect((await container.savedNight('night'))!.closedAt, june(2, 13, 5));
        expect(sentTo(container), '/morning/night');
      });

      test('counts the sleep if the app opens after it was stopped', () async {
        final container = await sleeping();
        final fake = await setAlarm(container, ringsAt: ringsAt);
        clock.now = june(2, 13, 2);
        await fake.stop();
        clock.now = june(2, 15);
        await start(container);
        expect((await container.savedNight('night'))!.closedAt, june(2, 13, 2));
        expect(sentTo(container), '/morning/night');
      });

      test('counts the sleep of whoever gets up before it rings', () async {
        final container = await sleeping();
        await setAlarm(container, ringsAt: ringsAt);
        clock.now = june(2, 12);
        final keeper = await start(container);
        await keeper.close('night');
        expect((await container.savedNight('night'))!.closedAt, june(2, 12));
      });

      test('ends the night once nobody can answer any more', () async {
        final container = await sleeping();
        await setAlarm(container, ringsAt: ringsAt);
        final keeper = await start(container);
        // The phone has not said yet that the alarm was missed.
        clock.now = june(2, 13, 9);
        await keeper.tend();
        expect(await isOpen(container), isTrue);
        clock.now = june(2, 13, 10);
        await keeper.tend();
        expect((await container.savedNight('night'))!.closedAt, june(2, 7));
      });

      test('of another night does not keep this one open', () async {
        final container = await sleeping();
        await setAlarm(container, nightId: 'other', ringsAt: ringsAt);
        clock.now = june(2, 12);
        await start(container);
        expect((await container.savedNight('night'))!.closedAt, june(2, 7));
      });
    });

    test('that does not work does not keep the night open', () async {
      final container = await sleepContainer(
        clock,
        schedule: usualSchedule,
        night: openNight(),
        overrides: [
          alarmStatusProvider.overrideWithValue(
            AsyncError(StateError('No alarm'), StackTrace.empty),
          ),
        ],
      );
      clock.now = june(2, 12);
      await start(container);
      expect((await container.savedNight('night'))!.closedAt, june(2, 7));
    });

    test('of another night changes nothing', () async {
      final container = await sleeping();
      final fake = await setAlarm(container, nightId: 'yesterday');
      final keeper = await start(container);
      clock.now = june(2, 7);
      await fake.stop();
      await catchUp(keeper);
      expect((await container.savedNight('night'))!.isOpen, isTrue);
    });

    test('stopped before the inn opened again changes nothing', () async {
      final container = await sleeping();
      final fake = await setAlarm(container);
      clock.now = june(2, 7);
      await fake.stop();
      await container
          .read(nightRepositoryProvider)
          .change(
            'night',
            (night) => night.close(june(2, 7)).reopen(june(2, 7, 5)),
          );
      clock.now = june(2, 7, 6);
      await start(container);
      expect((await container.savedNight('night'))!.isOpen, isTrue);
    });
  });

  group('a night from a wrong clock', () {
    final future = plannedNight(300);

    Future<ProviderContainer> correctedAt(DateTime now) async {
      clock.now = now;
      return await sleepContainer(
        clock,
        schedule: usualSchedule,
        night: openNight(plan: future, id: 'wrong'),
      );
    }

    test('is replaced by the one that is under way', () async {
      final container = await correctedAt(june(2, 1));
      await start(container);

      expect(await container.savedNight('wrong'), isNull);
      final open = await container.read(nightRepositoryProvider).loadOpen();
      expect(open!.plan, plannedNight());
      expect(sentTo(container), '/night');
    });

    test('excuses the night that passed', () async {
      final container = await correctedAt(june(2, 9));
      await start(container);

      expect(await container.savedNight('wrong'), isNull);
      expect(
        (await container.read(streakRepositoryProvider).load()).lastNight,
        plannedNight(),
      );
      expect(sentTo(container), '/');
    });

    test('never takes the pay of a night that waits for it', () async {
      final container = await sleepContainer(clock, schedule: usualSchedule);
      final nights = container.read(nightRepositoryProvider);
      await nights.open(openNight());
      await nights.change('night', (night) => night.close(june(2, 7)));
      clock.now = future.bedtime;
      await nights.open(openNight(plan: future, id: 'wrong'));

      clock.now = june(2, 9);
      await start(container);
      expect(await container.savedNight('wrong'), isNull);
      expect(
        (await container.read(streakRepositoryProvider).load()).lastNight,
        isNull,
      );
    });
  });

  group('a clock that falls back during the night', () {
    /// A streak of 20 until 31 May, and the inn open since 1 June.
    Future<ProviderContainer> asleep() async {
      final container = await sleepContainer(
        clock,
        schedule: usualSchedule,
        night: openNight(),
      );
      await container
          .read(streakRepositoryProvider)
          .change(
            (_) => Streak(current: 20, best: 20, lastNight: plannedNight(-1)),
          );
      return container;
    }

    for (final (time, wrong) in [
      ('by day', DateTime.utc(2026, 4, 22, 12)),
      ('at night', DateTime.utc(2026, 4, 22, 23, 30)),
    ]) {
      test('and shows weeks ago $time leaves the night alone', () async {
        final container = await asleep();
        final before = await container.read(streakRepositoryProvider).load();
        clock.now = wrong;
        final keeper = await start(container);
        expect(await container.savedNight('night'), openNight());
        expect(await container.read(streakRepositoryProvider).load(), before);
        expect((await keeper.open()).id, 'night');

        clock.now = june(2, 7);
        await keeper.close('night');
        final night = (await container.savedNight('night'))!;
        expect(night.timeAsleep, const Duration(hours: 8));
        expect(
          before.record(night.plan, NightScore.of(night).grade).current,
          21,
        );
      });
    }

    test('is also noticed by a night that waits for its pay', () async {
      final container = await sleepContainer(clock, schedule: usualSchedule);
      final nights = container.read(nightRepositoryProvider);
      await nights.open(openNight(plan: plannedNight(-1), id: 'earlier'));
      await nights.change('earlier', (night) => night.close(june(1, 7)));
      await nights.open(openNight());

      clock.now = DateTime.utc(2026, 4, 22, 12);
      await start(container);
      expect((await container.savedNight('night'))!.isOpen, isTrue);
    });
  });

  group('time zones', () {
    test('a flight does not move a night that is under way', () async {
      final container = await sleepContainer(
        clock,
        schedule: usualSchedule,
        zone: TestZone.changing(0, changesAt: june(2, 0), laterHours: -3),
        night: openNight(),
      );
      final keeper = await start(container);
      clock.now = june(2, 7);
      await keeper.close('night');
      final night = (await container.savedNight('night'))!;
      expect(night.plan, plannedNight());
      expect(night.timeAsleep, const Duration(hours: 8));
    });

    test('an alarm that rings early after a flight east', () async {
      final container = await sleepContainer(
        clock,
        schedule: usualSchedule,
        zone: TestZone.changing(0, changesAt: june(2, 0), laterHours: 3),
        night: openNight(),
      );
      final fake = container.read(gentleAlarmProvider) as FakeGentleAlarm
        ..toInstant = (_) => june(2, 4);
      await fake.schedule(
        alarm.AlarmPlan(
          nightId: 'night',
          wakeAt: alarm.WallTime(2026, 6, 2, 7, 0),
          text: alarm.AlarmText(
            title: 'Wake up',
            stopLabel: 'Stop',
            snoozeLabel: 'Snooze',
          ),
        ),
      );
      final keeper = await start(container);
      clock.now = june(2, 4, 1);
      await fake.stop();
      await catchUp(keeper);
      expect((await container.savedNight('night'))!.closedAt, june(2, 4, 1));
      expect(sentTo(container), '/morning/night');

      // It is ten past seven there, so the next night is a new one.
      clock.now = june(2, 4, 10);
      final next = await keeper.open();
      expect(next.id, isNot('night'));
      expect(next.plan.date, plannedNight(1).date);
      expect((await container.savedNight('night'))!.isOpen, isFalse);
    });

    for (final (name, zone, opensAt, hours) in [
      ('forward', TestZone.springForward, DateTime.utc(2026, 3, 8, 4), 7),
      ('back', TestZone.fallBack, DateTime.utc(2026, 11, 1, 3), 9),
    ]) {
      test('a night when the clocks go $name is $hours hours long', () async {
        clock.now = opensAt;
        final container = await sleepContainer(
          clock,
          schedule: usualSchedule,
          zone: zone,
        );
        final keeper = await start(container);
        final night = await keeper.open();
        expect(night.plan.bedtime, opensAt);

        // Left open, so it ends when the clocks show 07:00.
        clock.now = opensAt.add(const Duration(hours: 20));
        await keeper.tend();
        final closed = (await container.savedNight(night.id))!;
        expect(closed.timeAsleep, Duration(hours: hours));
        expect(closed.plan.localWakeTime, WallTime(7, 0));
        expect(NightScore.of(closed).total, 100);
      });
    }
  });

  test('a new schedule does not move a night that is under way', () async {
    final container = await sleepContainer(
      clock,
      schedule: usualSchedule,
      night: openNight(),
    );
    await start(container);
    await container
        .read(scheduleRepositoryProvider)
        .save(
          SleepSchedule.everyDay(
            SleepPlan(bedtime: WallTime(1, 0), wakeTime: WallTime(9, 0)),
          ),
        );
    expect((await container.savedNight('night'))!.plan, plannedNight());
  });

  testWidgets('looks again when the app comes back', (tester) async {
    final container = await sleepContainer(
      clock,
      schedule: usualSchedule,
      night: openNight(),
    );
    // Without waiting for real time, which stands still here.
    container.listen(nightKeeperProvider, (_, _) {});
    await container.read(nightKeeperProvider).tend();
    clock.now = june(2, 12);
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await container.read(nightKeeperProvider).tend();
    expect((await container.savedNight('night'))!.closedAt, june(2, 7));
  });
}
