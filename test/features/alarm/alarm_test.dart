import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ni_alarm/ni_alarm.dart';
import 'package:ni_alarm/ni_alarm_fake.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/local_time_zone.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/features/alarm/alarm.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/native/native.dart';

import '../../support/app_harness.dart';

final _routes = [
  GoRoute(
    path: '/',
    builder: (_, _) => const Center(child: AlarmNotice()),
    routes: [
      alarmRoute,
      ringingRoute,
      GoRoute(
        path: 'morning',
        builder: (_, _) => const PixelText('The morning'),
      ),
    ],
  ),
];

final class _India extends LocalTimeZone {
  const new();

  @override
  Duration offsetAt(DateTime utc) => const Duration(hours: 5, minutes: 30);
}

/// From 23:00 to 07:00 in India.
final _night = Night.open(
  id: 'night-1',
  plan: PlannedNight(
    date: LocalDate(2026, 12, 28),
    bedtime: DateTime.utc(2026, 12, 28, 17, 30),
    wakeTime: _wakeTime,
    bedtimeOffset: const Duration(hours: 5, minutes: 30),
    wakeOffset: const Duration(hours: 5, minutes: 30),
  ),
  at: DateTime.utc(2026, 12, 28, 17),
);
final _wakeTime = DateTime.utc(2026, 12, 29, 1, 30);

void main() {
  late DateTime now;
  late FakeGentleAlarm phone;
  late ProviderContainer container;

  Future<void> create({Map<String, Object> preferences = const {}}) async {
    now = DateTime.utc(2026, 12, 28, 17);
    container = await createTestContainer(
      now: () => now,
      preferences: preferences,
      routes: _routes,
      startup: [alarmKeeperProvider, ringingPresenterProvider],
      overrides: [timeZoneProvider.overrideWithValue(const _India())],
    );
    phone = (container.read(gentleAlarmProvider) as FakeGentleAlarm)
      ..toInstant = (time) => DateTime.utc(
        time.year,
        time.month,
        time.day,
        time.hour,
        time.minute,
      ).subtract(const Duration(hours: 5, minutes: 30));
  }

  Future<void> open() => container.read(nightRepositoryProvider).open(_night);

  Future<void> close() => container
      .read(nightRepositoryProvider)
      .change(_night.id, (night) => night.close(now));

  /// Lets the database and the alarm answer each other, then the screens move.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump();
    }
    await tester.pumpAndSettle();
  }

  Future<void> letRun(WidgetTester tester, Future<Object?> work) async {
    await settle(tester);
    await work;
    await settle(tester);
  }

  AlarmStatus status() => container.read(alarmStatusProvider).requireValue;

  void comeBack(WidgetTester tester) {
    [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
  }

  group('the alarm of the night', () {
    testWidgets('is set by opening the inn and removed by closing it', (
      tester,
    ) async {
      await create();
      await pumpApp(tester, container);
      expect(status().phase, AlarmPhase.none);

      await letRun(tester, open());
      expect(status().phase, AlarmPhase.scheduled);
      expect(status().nextRing, _wakeTime);
      expect(phone.plans.single.nightId, 'night-1');

      await letRun(tester, close());
      expect(status().phase, AlarmPhase.none);
    });

    testWidgets('is left alone by what happens during the night', (
      tester,
    ) async {
      await create();
      await letRun(tester, open());
      await pumpApp(tester, container);
      await settle(tester);
      await letRun(
        tester,
        container
            .read(nightRepositoryProvider)
            .change(
              _night.id,
              (night) => night.withEvent(BlockedAppOpened(now)),
            ),
      );
      expect(phone.plans, hasLength(1));
    });

    testWidgets('is not set while it is off', (tester) async {
      await create(preferences: {'alarm.on': false});
      await letRun(tester, open());
      await pumpApp(tester, container);
      await settle(tester);
      expect(status().phase, AlarmPhase.none);
      expect(find.text('Alarm is off'), findsOneWidget);
    });

    testWidgets('is set once the permission is given', (tester) async {
      await create();
      phone.granted.remove(AlarmPermission.exactAlarms);
      comeBack(tester);
      await letRun(tester, open());
      await pumpApp(tester, container);
      await settle(tester);
      expect(find.text('The alarm cannot ring yet'), findsOneWidget);

      phone.granted.add(AlarmPermission.exactAlarms);
      comeBack(tester);
      await settle(tester);
      expect(status().phase, AlarmPhase.scheduled);
      expect(find.text('Alarm at 7:00 AM'), findsOneWidget);
    });

    testWidgets(
      'does not ring again when the app starts after it was stopped',
      (tester) async {
        await create();
        await letRun(tester, open());
        await pumpApp(tester, container);
        await settle(tester);
        now = _wakeTime;
        await phone.stop();
        // As if the user flew west, which makes the wake time come again.
        now = _wakeTime.subtract(const Duration(hours: 3));
        container.invalidate(alarmKeeperProvider);
        await settle(tester);
        expect(phone.plans, hasLength(1));
        expect(status().stoppedAt, _wakeTime);
      },
    );
  });

  group('the notice', () {
    Future<void> openNight(WidgetTester tester) async {
      await pumpApp(tester, container);
      await letRun(tester, open());
    }

    testWidgets('promises an alarm while no night is open', (tester) async {
      await create();
      await pumpApp(tester, container);
      await settle(tester);
      expect(find.text('Alarm at your wake time'), findsOneWidget);
    });

    testWidgets('says when the phone refuses the alarm', (tester) async {
      await create();
      phone.scheduleProblem = AlarmScheduling.unsupported;
      await openNight(tester);
      expect(find.text('The alarm is not set'), findsOneWidget);
    });

    testWidgets('says when setting it fails', (tester) async {
      await create();
      phone.scheduleError = Exception('The phone is full');
      final report = FlutterError.onError;
      FlutterError.onError = (_) {};
      await openNight(tester);
      FlutterError.onError = report;
      expect(find.text('The alarm is not set'), findsOneWidget);
      phone.scheduleError = null;
      await tester.pump(const Duration(seconds: 10));
      await settle(tester);
      expect(find.text('Alarm at 7:00 AM'), findsOneWidget);
    });

    testWidgets('says when it was missed', (tester) async {
      await create();
      await openNight(tester);
      now = _wakeTime.add(const Duration(minutes: 20));
      phone.tick();
      await settle(tester);
      expect(find.text('Nobody answered the alarm at 7:00 AM'), findsOneWidget);
    });

    testWidgets('warns when the phone would keep it silent', (tester) async {
      await create();
      phone.silencedBy.add(AlarmSilence.volume);
      comeBack(tester);
      await openNight(tester);
      expect(find.text('Alarm at 7:00 AM'), findsOneWidget);
      expect(
        find.text('The alarm volume is at zero. Turn it up.'),
        findsOneWidget,
      );
      container.read(routerProvider).go('/alarm');
      await settle(tester);
      expect(find.text('Your phone is too quiet'), findsOneWidget);
    });
  });

  group('while it rings', () {
    Future<void> ring(WidgetTester tester) async {
      await create();
      await letRun(tester, open());
      await pumpApp(tester, container);
      await settle(tester);
      now = _wakeTime;
      phone.tick();
      await settle(tester);
    }

    testWidgets('the app offers to snooze or stop', (tester) async {
      await ring(tester);
      expect(find.text('Good morning, innkeeper'), findsOneWidget);
      await expectLater(
        find.byType(WidgetsApp),
        matchesGoldenFile('goldens/ringing.png'),
      );

      await tester.tap(find.text('Snooze'));
      await settle(tester);
      expect(find.text('Snoozing until 7:09 AM'), findsOneWidget);
      expect(find.text('Snooze'), findsNothing);

      await tester.tap(find.text("I'm up"));
      await settle(tester);
      expect(status().stoppedAt, now);
      expect(find.text('The alarm is done for this night'), findsOneWidget);
    });

    testWidgets('going back does not hide the stop button', (tester) async {
      await ring(tester);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.text("I'm up"), findsOneWidget);
    });

    testWidgets('it comes back after a snooze that was left', (tester) async {
      await ring(tester);
      await phone.snooze();
      await settle(tester);
      await tester.binding.handlePopRoute();
      await settle(tester);
      expect(find.text('Snoozing until 7:09 AM'), findsOneWidget);
      expect(find.byType(AlarmNotice), findsOneWidget);

      now = now.add(const Duration(minutes: 9));
      phone.tick();
      await settle(tester);
      expect(find.text('The inn is waking up'), findsOneWidget);
    });

    testWidgets('closing leaves the morning that opened meanwhile', (
      tester,
    ) async {
      await ring(tester);
      final subscription = phone.statuses().listen((status) {
        if (status.stoppedAt == null) return;
        container.read(routerProvider).go('/morning');
      });
      addTearDown(subscription.cancel);
      await tester.tap(find.text("I'm up"));
      await settle(tester);
      expect(find.text('The morning'), findsOneWidget);
    });

    testWidgets('it comes back when another screen opens', (tester) async {
      await ring(tester);
      container.read(routerProvider).go('/morning');
      await settle(tester);
      expect(find.text("I'm up"), findsOneWidget);

      await tester.tap(find.text("I'm up"));
      await settle(tester);
      expect(find.text('The morning'), findsOneWidget);
    });

    testWidgets('an app that starts now shows it', (tester) async {
      await create();
      await phone.schedule(
        AlarmPlan(
          nightId: 'night-1',
          wakeAt: WallTime(2026, 12, 29, 7, 0),
          text: AlarmText(title: '', stopLabel: '', snoozeLabel: ''),
        ),
      );
      await letRun(tester, open());
      now = _wakeTime;
      phone.tick();
      await tester.pump();
      await pumpApp(tester, container);
      await settle(tester);
      expect(find.text("I'm up"), findsOneWidget);
    });

    testWidgets('it fits a small phone with text at twice the size', (
      tester,
    ) async {
      await create();
      await letRun(tester, open());
      await pumpApp(
        tester,
        container,
        size: const Size(320, 480),
        textScale: 2,
      );
      await settle(tester);
      now = _wakeTime;
      phone.tick();
      await settle(tester);
      expect(tester.takeException(), isNull);
      await tester.ensureVisible(find.text("I'm up"));
    });
  });

  group('the alarm screen', () {
    testWidgets('shows the choices', (tester) async {
      await create();
      await pumpApp(tester, container, location: '/alarm');
      await settle(tester);
      await expectLater(
        find.byType(WidgetsApp),
        matchesGoldenFile('goldens/alarm.png'),
      );
    });

    testWidgets('changes the alarm of tonight', (tester) async {
      await create();
      await letRun(tester, open());
      await pumpApp(tester, container, location: '/alarm');
      await settle(tester);
      final slider = find.byWidgetPredicate(
        (widget) =>
            widget is PixelSlider && widget.semanticLabel == 'Snooze for',
      );
      await tester.drag(slider, const Offset(300, 0));
      await settle(tester);
      expect(find.text('15 minutes'), findsOneWidget);
      expect(phone.plans.last.snooze, const Duration(minutes: 15));

      await tester.tap(find.text('Vibrate too'));
      await settle(tester);
      expect(phone.plans.last.vibrate, isFalse);

      await tester.tap(find.text('Wake me gently'));
      await settle(tester);
      expect(status().phase, AlarmPhase.none);
      expect(find.text('Vibrate too'), findsNothing);
    });

    testWidgets('asks for what is missing', (tester) async {
      await create();
      phone.granted.clear();
      comeBack(tester);
      await pumpApp(tester, container, location: '/alarm');
      await settle(tester);
      await expectLater(
        find.byType(WidgetsApp),
        matchesGoldenFile('goldens/alarm_permissions.png'),
      );

      await tester.tap(find.text('Ring on time'));
      await settle(tester);
      expect(phone.granted, {AlarmPermission.exactAlarms});
      expect(find.text('Ring on time'), findsNothing);
      expect(find.text('Show the alarm'), findsOneWidget);
    });

    testWidgets('fits a small phone with text at twice the size', (
      tester,
    ) async {
      await create();
      phone.granted.clear();
      comeBack(tester);
      await pumpApp(
        tester,
        container,
        location: '/alarm',
        size: const Size(320, 480),
        textScale: 2,
      );
      await settle(tester);
      expect(tester.takeException(), isNull);
    });
  });
}
