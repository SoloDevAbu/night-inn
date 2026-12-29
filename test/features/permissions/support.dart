import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ni_alarm/ni_alarm_fake.dart';
import 'package:ni_blocking/ni_blocking_fake.dart';
import 'package:ni_night/ni_night_fake.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/permissions/permissions.dart';
import 'package:night_inn/features/sleep/sleep.dart';

import '../../domain/support.dart';
import '../../support/app_harness.dart';

export '../../domain/support.dart' show utcZone;

const reels = 'com.example.reels';

/// An hour before bedtime, so the night can open without another question.
final evening = DateTime.utc(2026, 6, 1, 22);

/// The night screen and the permissions, on a phone that allows nothing.
Future<ProviderContainer> createPermissionsContainer({
  List<String> apps = const [reels],
  bool alarm = true,
  bool recording = false,
  Map<String, Object> preferences = const {},
  List<Override> overrides = const [],
}) async {
  final container = await createTestContainer(
    now: () => evening,
    preferences: {
      'blocking.apps': apps,
      'alarm.on': alarm,
      'recording.enabled': recording,
      ...preferences,
    },
    overrides: [timeZoneProvider.overrideWithValue(utcZone), ...overrides],
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const SizedBox(),
        routes: [nightRoute, bedtimesRoute, permissionsRoute],
      ),
    ],
    startup: const [],
  );
  container.blocker.granted.clear();
  container.alarm.granted.clear();
  container.recorder.noticeAllowed = false;
  return container;
}

extension Phone on ProviderContainer {
  FakeAppBlocker get blocker => read(appBlockerProvider) as FakeAppBlocker;
  FakeGentleAlarm get alarm => read(gentleAlarmProvider) as FakeGentleAlarm;
  FakeNightRecorder get recorder =>
      read(nightRecorderProvider) as FakeNightRecorder;

  Future<Night?> get openNight => read(nightRepositoryProvider).loadOpen();
}

/// Lets queries answer and shows what follows from them.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 8; i++) {
    await tester.pump();
  }
}

Future<void> tapText(WidgetTester tester, String text) async {
  if (find.text(text).evaluate().isEmpty) {
    await tester.scrollUntilVisible(
      find.text(text),
      100,
      scrollable: find.byType(Scrollable).last,
    );
  }
  await tester.ensureVisible(find.text(text).last);
  await tester.pump();
  await tester.tap(find.text(text).last);
  await settle(tester);
}

/// The user leaves for the phone's settings and comes back.
Future<void> leaveAndReturn(WidgetTester tester) async {
  [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ].forEach(tester.binding.handleAppLifecycleStateChanged);
  await settle(tester);
}
