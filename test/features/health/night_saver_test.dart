import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ni_health/ni_health.dart';
import 'package:ni_health/ni_health_fake.dart';
import 'package:night_inn/app/first_inn.dart';
import 'package:night_inn/features/arrivals/arrivals.dart';
import 'package:night_inn/features/health/health_settings.dart';
import 'package:night_inn/features/health/health_status.dart';
import 'package:night_inn/features/health/night_saver.dart';

import '../../support/app_harness.dart';
import 'support.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  Future<ProviderContainer> start({
    bool on = true,
    bool settles = false,
    Map<String, Object> preferences = const {},
  }) async {
    final container = await createTestContainer(
      now: () => noon,
      preferences: {'health.save_nights': on, ...preferences},
      startup: [
        healthConsentProvider,
        nightSavingProvider,
        if (settles) nightSettlerProvider,
      ],
    );
    healthOf(container).granted.addAll(HealthPermission.values);
    await container.read(firstInnProvider.future);
    return container;
  }

  /// Lets the database report a change and the saver finish.
  Future<void> wait() => pumpEventQueue(times: 200);

  void comeBack() {
    binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  }

  List<String> idsIn(ProviderContainer container) => [
    for (final session in healthOf(container).sessions) session.id,
  ];

  test('writes a night once it is settled, and only once', () async {
    final container = await start();
    final health = healthOf(container);
    final night = await addNight(container);
    await wait();
    expect(health.sessions, isEmpty);

    await settle(container, night);
    await wait();
    expect(health.sessions.single.id, night.id);
    expect(health.sessions.single.asleep, night.timeAsleep);

    // The user deletes it in Health Connect. It must stay away.
    health.sessions.clear();
    comeBack();
    await wait();
    container.invalidate(nightSavingProvider);
    await wait();
    expect(health.sessions, isEmpty);
  });

  test('writes a night that the app itself settles', () async {
    final container = await start(settles: true);
    final night = await addNight(container);
    await wait();
    expect(healthOf(container).sessions.single.id, night.id);
  });

  test('writes nothing until the user turns it on', () async {
    final container = await start(on: false);
    for (final days in [-40, -1, 0]) {
      await settle(container, await addNight(container, days));
    }
    await wait();
    expect(healthOf(container).sessions, isEmpty);

    // Then the last 30 days, but nothing older.
    await container.read(saveNightsProvider.notifier).set(true);
    await wait();
    expect(idsIn(container), ['night-2026-05-31', 'night-2026-06-01']);

    await container.read(saveNightsProvider.notifier).set(false);
    await settle(container, await addNight(container, 1));
    await wait();
    expect(idsIn(container), hasLength(2));
  });

  test('tries again when the user comes back', () async {
    final container = await start();
    final health = healthOf(container)..problem = HealthProblem.failed;
    await settle(container, await addNight(container));
    await wait();
    expect(health.sessions, isEmpty);
    expect(container.read(savedNightIdsProvider), isEmpty);

    health.problem = null;
    comeBack();
    await wait();
    expect(idsIn(container), ['night-2026-06-01']);
  });

  test('a permission that was taken back turns saving off for good', () async {
    final container = await start();
    final health = healthOf(container)..granted.clear();
    comeBack();
    await wait();
    expect(container.read(saveNightsProvider), isFalse);

    // Such as to show the sleep of other apps.
    health.granted.addAll(HealthPermission.values);
    await settle(container, await addNight(container));
    comeBack();
    await wait();
    expect(health.sessions, isEmpty);
  });

  test('an answer that never came turns nothing off', () async {
    final container = await start();
    final health = healthOf(container)
      ..granted.clear()
      ..problem = HealthProblem.failed;
    comeBack();
    await wait();
    health
      ..problem = null
      ..available = HealthAvailability.needsInstall;
    comeBack();
    await wait();
    expect(container.read(saveNightsProvider), isTrue);
  });

  test('one night that fails does not hold up the others', () async {
    final container = await start();
    healthOf(container).beforeWrite = (session) async =>
        session.id == 'night-2026-05-31' ? HealthProblem.failed : null;
    await settle(container, await addNight(container, -1));
    await settle(container, await addNight(container));
    await wait();

    expect(idsIn(container), ['night-2026-06-01']);
    expect(container.read(savedNightIdsProvider), ['night-2026-06-01']);
  });

  test('a night that was being written is deleted too', () async {
    final container = await start();
    final slow = _SlowWrites(healthOf(container));
    await settle(container, await addNight(container));
    await wait();
    expect(slow.hasStarted, isTrue);

    final deleting = container.read(nightSaverProvider).deleteAll();
    slow.gate.complete();
    expect(await deleting, isNull);
    await wait();
    expect(healthOf(container).sessions, isEmpty);
  });

  test('turning it off stops before the next night', () async {
    final container = await start();
    final slow = _SlowWrites(healthOf(container));
    await settle(container, await addNight(container, -1));
    await wait();
    expect(slow.hasStarted, isTrue);
    await settle(container, await addNight(container));
    await wait();

    await container.read(saveNightsProvider.notifier).set(false);
    slow.gate.complete();
    await wait();
    expect(idsIn(container), ['night-2026-05-31']);
  });

  test('forgets the ids of nights that are long gone', () async {
    final old = [for (var i = 0; i < 90; i++) 'old-$i'];
    final container = await start(preferences: {'health.saved_night_ids': old});
    await settle(container, await addNight(container));
    await wait();

    final ids = container.read(savedNightIdsProvider);
    expect(ids, hasLength(90));
    expect(ids.first, 'old-1');
    expect(ids.last, 'night-2026-06-01');
  });
}

/// Holds back every write until the gate opens.
class _SlowWrites {
  new(FakeSleepHealth health) {
    health.beforeWrite = (_) async {
      hasStarted = true;
      await gate.future;
      return null;
    };
  }

  final gate = Completer<void>();
  bool hasStarted = false;
}
