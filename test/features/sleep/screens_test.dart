import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/time/local_time_zone.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/domain/time/wall_time.dart';
import 'package:night_inn/features/sleep/sleep.dart';
import 'package:night_inn/features/sleep/sleep_strings.dart';

import '../../domain/support.dart';
import '../../support/app_harness.dart';
import 'support.dart';

DateTime june(int day, int hour, [int minute = 0]) =>
    DateTime.utc(2026, 6, day, hour, minute);

void main() {
  late TestClock clock;
  setUp(() => clock = TestClock());

  Future<ProviderContainer> show(
    WidgetTester tester, {
    String location = nightLocation,
    SleepSchedule? schedule,
    Night? night,
    LocalTimeZone zone = utcZone,
    Size size = const Size(360, 780),
    double textScale = 1,
  }) async {
    final container = await sleepContainer(
      clock,
      schedule: schedule,
      night: night,
      zone: zone,
    );
    await pumpApp(
      tester,
      container,
      location: location,
      size: size,
      textScale: textScale,
    );
    await settle(tester);
    return container;
  }

  Future<void> tap(WidgetTester tester, String text) async {
    // Rows far down do not exist until they are scrolled to.
    if (find.text(text).evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        find.text(text),
        100,
        scrollable: find.byType(Scrollable).last,
      );
    }
    await tester.ensureVisible(find.text(text));
    await tester.pump();
    await tester.tap(find.text(text));
    await settle(tester);
  }

  void moveApp(WidgetTester tester, List<AppLifecycleState> states) =>
      states.forEach(tester.binding.handleAppLifecycleStateChanged);

  Future<void> expectImage(String name) => expectLater(
    find.byType(WidgetsApp),
    matchesGoldenFile('goldens/$name.png'),
  );

  /// Lets the clock and the timers of the app run on together.
  Future<void> pass(WidgetTester tester, Duration time) async {
    clock.now = clock.now.add(time);
    await tester.pump(time);
    await settle(tester);
  }

  testWidgets('a first night, from choosing a bedtime to the morning', (
    tester,
  ) async {
    final container = await show(tester);
    expect(find.text('When do you sleep?'), findsOneWidget);
    await expectImage('first_bedtime');

    await tap(tester, 'Save');
    expect(
      await container.read(scheduleRepositoryProvider).load(),
      usualSchedule,
    );
    expect(find.text('Bedtime in 1 h'), findsOneWidget);
    await expectImage('tonight');

    await tap(tester, 'Open the Inn');
    expect(find.text('9 h to go'), findsOneWidget);

    clock.now = june(2, 6, 58);
    await pass(tester, const Duration(minutes: 1));
    expect(find.text('6:59 AM'), findsOneWidget);
    await tap(tester, "I'm awake");

    expect(container.location, startsWith('/morning/'));
    expect(find.text('A wonderful night'), findsOneWidget);
    expect(find.text('8 h 59 min'), findsOneWidget);
    await expectImage('morning');

    await tap(tester, 'To the inn');
    expect(container.location, '/');
  });

  group('tonight', () {
    testWidgets('asks before opening long before bedtime', (tester) async {
      clock.now = june(1, 14);
      final container = await show(tester, schedule: usualSchedule);
      await tap(tester, 'Open the Inn');
      expect(find.textContaining('Sleep counts from 10:00 PM'), findsOneWidget);

      await tap(tester, 'Not yet');
      expect(await container.read(nightRepositoryProvider).loadOpen(), isNull);

      await tap(tester, 'Open the Inn');
      await tester.tap(find.text('Open the Inn').last);
      await settle(tester);
      expect(
        (await container.read(nightRepositoryProvider).loadOpen())?.openedAt,
        clock.now,
      );
    });

    testWidgets('counts down as time passes', (tester) async {
      clock.now = june(1, 22, 58);
      await show(tester, schedule: usualSchedule);
      expect(find.text('Bedtime in 2 min'), findsOneWidget);
      await pass(tester, const Duration(minutes: 1));
      expect(find.text('Bedtime in 1 min'), findsOneWidget);
      await pass(tester, const Duration(minutes: 1));
      expect(find.text('It is bedtime. The lamps are lit.'), findsOneWidget);
      await pass(tester, const Duration(minutes: 1));
      expect(find.textContaining('Bedtime was 1 min ago'), findsOneWidget);
    });

    testWidgets('shows last night, but not as something to go back to', (
      tester,
    ) async {
      clock.now = june(2, 7);
      final container = await sleepContainer(
        clock,
        schedule: usualSchedule,
        night: openNight(),
      );
      await container.read(nightKeeperProvider).close('night');
      clock.now = june(2, 20);
      await pumpApp(tester, container, location: nightLocation);
      await settle(tester);

      expect(find.text('Open the Inn'), findsOneWidget);
      expect(find.text('8 h asleep'), findsOneWidget);
      await tap(tester, 'Last night');
      expect(find.text('A wonderful night'), findsOneWidget);
    });

    testWidgets('names an older night by its day', (tester) async {
      clock.now = june(2, 7);
      final container = await sleepContainer(
        clock,
        schedule: usualSchedule,
        night: openNight(),
      );
      await container.read(nightKeeperProvider).close('night');
      clock.now = june(3, 20);
      await pumpApp(tester, container, location: nightLocation);
      await settle(tester);
      expect(find.text('Last night'), findsNothing);
      expect(find.text('Monday night'), findsOneWidget);
    });

    testWidgets('offers to go back only to the night that would reopen', (
      tester,
    ) async {
      clock.now = june(2, 3);
      final container = await sleepContainer(
        clock,
        schedule: usualSchedule,
        night: openNight(),
      );
      await container.read(nightKeeperProvider).close('night');
      final schedules = container.read(scheduleRepositoryProvider);
      Future<void> sleepFrom(int bedtime, int wakeTime) => schedules.save(
        SleepSchedule.everyDay(
          SleepPlan(
            bedtime: WallTime(bedtime, 0),
            wakeTime: WallTime(wakeTime, 0),
          ),
        ),
      );
      await sleepFrom(8, 16);
      await pumpApp(tester, container, location: nightLocation);
      await settle(tester);
      expect(find.text('Back to sleep'), findsNothing);
      expect(find.text('8:00 AM to 4:00 PM'), findsOneWidget);
      await tap(tester, 'Open the Inn');
      expect(find.text('Open this early?'), findsOneWidget);
      await tap(tester, 'Not yet');

      await sleepFrom(23, 9);
      clock.now = june(2, 8);
      await settle(tester);
      await pass(tester, const Duration(minutes: 1));
      expect(find.text('You can still go back to sleep.'), findsOneWidget);
      await tap(tester, 'Back to sleep');
      expect((await container.savedNight('night'))!.isOpen, isTrue);
    });

    testWidgets('follows the 24 hour clock of the phone', (tester) async {
      tester.platformDispatcher.alwaysUse24HourFormatTestValue = true;
      await show(tester, schedule: usualSchedule);
      expect(find.text('23:00 to 07:00'), findsOneWidget);
    });
  });

  group('night mode', () {
    testWidgets('closing too early asks first and can be undone', (
      tester,
    ) async {
      clock.now = june(2, 3);
      final container = await show(
        tester,
        schedule: usualSchedule,
        night: openNight(),
      );
      expect(find.text('Alarm at 7:00 AM'), findsOneWidget);
      await expectImage('night_mode');

      await tap(tester, 'Close the inn');
      await tap(tester, 'Keep it open');
      expect((await container.savedNight('night'))!.isOpen, isTrue);

      await tap(tester, 'Close the inn');
      await tester.tap(find.text('Close the inn').last);
      await settle(tester);
      expect((await container.savedNight('night'))!.isOpen, isFalse);
      await expectImage('paused');

      await tap(tester, 'Back to sleep');
      expect((await container.savedNight('night'))!.isOpen, isTrue);
      expect(find.text('Close the inn'), findsOneWidget);
    });

    testWidgets('shows all times where the phone is now', (tester) async {
      clock.now = june(2, 0);
      await show(
        tester,
        schedule: usualSchedule,
        night: openNight(),
        // The night was planned in UTC.
        zone: const TestZone(-3),
      );
      expect(find.text('9:00 PM'), findsOneWidget);
      expect(find.text('Wake up at 4:00 AM'), findsOneWidget);
      expect(find.text('7 h to go'), findsOneWidget);
      await tap(tester, 'Close the inn');
      expect(find.textContaining('again until 4:00 AM'), findsOneWidget);
      await tester.tap(find.text('Close the inn').last);
      await settle(tester);
      expect(find.text('8:00 PM to 4:00 AM'), findsOneWidget);
    });

    testWidgets('says good morning after the wake time', (tester) async {
      clock.now = june(2, 7, 30);
      await show(tester, schedule: usualSchedule, night: openNight());
      expect(find.text('Good morning, innkeeper!'), findsOneWidget);
      expect(find.textContaining('to go'), findsNothing);
      expect(find.textContaining('alarm'), findsNothing);
      await expectImage('wake_up');
    });

    testWidgets('ends by itself if it stays on until noon', (tester) async {
      clock.now = june(2, 10, 59);
      final container = await show(
        tester,
        schedule: usualSchedule,
        night: openNight(),
      );
      expect(container.location, '/night');
      await pass(tester, const Duration(minutes: 1));
      expect(container.location, '/morning/night');
      expect((await container.savedNight('night'))!.closedAt, june(2, 7));
    });

    testWidgets('rests while the app is hidden, then catches up', (
      tester,
    ) async {
      clock.now = june(2, 3);
      await show(tester, schedule: usualSchedule, night: openNight());
      moveApp(tester, [AppLifecycleState.inactive, AppLifecycleState.hidden]);
      await pass(tester, const Duration(minutes: 5));
      expect(find.text('3:00 AM'), findsOneWidget);

      moveApp(tester, [AppLifecycleState.inactive, AppLifecycleState.resumed]);
      await settle(tester);
      expect(find.text('3:05 AM'), findsOneWidget);
    });
  });

  group('the morning', () {
    testWidgets('of a bad night is kind', (tester) async {
      var night = openNight(at: june(2, 1, 10));
      for (var i = 0; i < 9; i++) {
        night = night.withEvent(BlockedAppOpened(june(2, 1, 15 + 3 * i)));
      }
      clock.now = june(2, 5, 40);
      final container = await sleepContainer(clock, schedule: usualSchedule);
      final nights = container.read(nightRepositoryProvider);
      await nights.open(openNight(at: night.openedAt));
      await nights.change('night', (_) => night.close(june(2, 5, 40)));
      await pumpApp(tester, container, location: morningLocation('night'));
      await settle(tester);

      expect(find.text('A haunted night'), findsOneWidget);
      expect(find.text('2 h 10 min late'), findsOneWidget);
      expect(find.text('9'), findsOneWidget);
      expect(find.bySemanticsLabel('1 of 4 moons'), findsOneWidget);
      await expectImage('haunted_morning');
    });

    testWidgets('follows what is found out later', (tester) async {
      clock.now = june(2, 7);
      final container = await sleepContainer(
        clock,
        schedule: usualSchedule,
        night: openNight(),
      );
      final nights = container.read(nightRepositoryProvider);
      final closed = await nights.change('night', (it) => it.close(clock.now));
      await pumpApp(tester, container, location: morningLocation('night'));
      await settle(tester);
      expect(find.text('0'), findsOneWidget);

      await nights.change(
        'night',
        (_) => openNight()
            .withEvent(BlockedAppOpened(june(2, 1)))
            .close(closed.closedAt!),
      );
      await settle(tester);
      expect(find.text('1'), findsOneWidget);
    });

    testWidgets('says how long unlocked apps were open', (tester) async {
      clock.now = june(2, 7);
      final night = openNight()
          .withEvent(EmergencyUnlocked(june(2, 1)))
          .close(clock.now);
      final container = await sleepContainer(
        clock,
        schedule: usualSchedule,
        night: night,
      );
      await pumpApp(tester, container, location: morningLocation('night'));
      await settle(tester);
      expect(find.text(SleepStrings.inApps), findsNothing);

      await container
          .read(nightRepositoryProvider)
          .change(
            'night',
            (night) =>
                night.withAppUse([(from: june(2, 1, 5), to: june(2, 3, 20))]),
          );
      await settle(tester);
      expect(find.text(SleepStrings.inApps), findsOneWidget);
      expect(find.text('2 h 15 min'), findsOneWidget);
    });

    testWidgets('of an unknown or open night has nothing to tell', (
      tester,
    ) async {
      clock.now = june(2, 3);
      final container = await show(
        tester,
        location: morningLocation('nobody'),
        schedule: usualSchedule,
        night: openNight(),
      );
      const nothing = 'There is nothing to tell about this night yet.';
      expect(find.text(nothing), findsOneWidget);

      container.read(nightKeeperProvider);
      await settle(tester);
      await pumpApp(tester, container, location: morningLocation('night'));
      await settle(tester);
      expect(find.text(nothing), findsOneWidget);
    });
  });

  group('bedtimes', () {
    testWidgets('can differ between nights', (tester) async {
      final container = await show(
        tester,
        location: bedtimesLocation,
        schedule: usualSchedule,
      );
      await expectImage('bedtimes');

      await tap(tester, 'Friday');
      expect(find.text('Friday night'), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Bedtime. Hour up'));
      await tester.pump();
      await tap(tester, 'Sat');
      await expectImage('bedtime');
      await tap(tester, 'Save');

      expect(container.location, bedtimesLocation);
      final late = SleepPlan(bedtime: WallTime(0, 0), wakeTime: WallTime(7, 0));
      expect(
        await container.read(scheduleRepositoryProvider).load(),
        usualSchedule
            .withPlan(DateTime.friday, late)
            .withPlan(DateTime.saturday, late),
      );
      expect(find.text('12:00 AM to 7:00 AM'), findsNWidgets(2));
    });

    testWidgets('refuse a night that is too short, or for no day', (
      tester,
    ) async {
      final container = await show(
        tester,
        location: '$bedtimesLocation/1',
        schedule: SleepSchedule.everyDay(
          SleepPlan(bedtime: WallTime(4, 0), wakeTime: WallTime(7, 0)),
        ),
      );
      await tester.tap(find.bySemanticsLabel('Bedtime. Hour up'));
      await tester.pump();
      expect(find.textContaining('Even ghosts need 3 h'), findsOneWidget);
      await tap(tester, 'Save');
      expect(container.location, '$bedtimesLocation/1');

      await tester.ensureVisible(find.bySemanticsLabel('Bedtime. Hour down'));
      await tester.tap(find.bySemanticsLabel('Bedtime. Hour down'));
      await tap(tester, 'Mon');
      await tap(tester, 'Save');
      expect(container.location, '$bedtimesLocation/1');
    });

    testWidgets('say that an open night keeps its times', (tester) async {
      await show(
        tester,
        location: bedtimesLocation,
        schedule: usualSchedule,
        night: openNight(at: clock.now),
      );
      expect(find.textContaining('The inn is open now'), findsOneWidget);
    });

    testWidgets('a day that does not exist leads to the list', (tester) async {
      final container = await show(
        tester,
        location: '$bedtimesLocation/8',
        schedule: usualSchedule,
      );
      expect(container.location, bedtimesLocation);
    });
  });

  for (final (name, location, hour) in [
    ('tonight', nightLocation, 22),
    ('bedtimes', bedtimesLocation, 22),
    ('one bedtime', '$bedtimesLocation/3', 22),
    ('the first bedtime', nightLocation, null),
    ('night mode', nightLocation, 27),
    ('the morning', '/morning/night', 31),
  ]) {
    testWidgets('$name fits a small phone with text at twice the size', (
      tester,
    ) async {
      clock.now = june(1, 0).add(Duration(hours: hour ?? 22));
      final container = await sleepContainer(
        clock,
        schedule: hour == null ? null : usualSchedule,
        night: (hour ?? 0) > 24 ? openNight() : null,
      );
      if (location.startsWith('/morning')) {
        await container.read(nightKeeperProvider).close('night');
      }
      await pumpApp(
        tester,
        container,
        location: location,
        size: const Size(320, 480),
        textScale: 2,
      );
      await settle(tester);
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(ListView), const Offset(0, -2000));
      await tester.pump();
      expect(tester.takeException(), isNull);
    });
  }
}
