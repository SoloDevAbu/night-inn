import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ni_blocking/ni_blocking.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/features/blocking/block_screen_content.dart';
import 'package:night_inn/features/blocking/blocking.dart';

import '../../data/telemetry/fake_telemetry_service.dart';
import 'support.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();

  late DateTime now;
  setUp(() => now = bedtime);

  Future<ProviderContainer> start({List<String> chosen = const [reels]}) =>
      createBlockingContainer(now: () => now, chosen: chosen);

  /// Lets the database tell the provider, then waits until it is done.
  Future<NightBlocking> settled(ProviderContainer container) async {
    await pumpEventQueue();
    await container.read(nightBlockingProvider.notifier).sync();
    final status = container.read(nightBlockingProvider);
    return status;
  }

  test('blocks by itself from opening to closing the inn', () async {
    final container = await start();
    expect(await settled(container), NightBlocking.off);

    await container.openInn();
    await pumpEventQueue();
    expect(container.read(nightBlockingProvider), NightBlocking.on);
    final running = (await container.phone.activePlan())!;
    expect(running.nightId, 'night-1');
    expect(running.appIds, {reels});
    expect(running.until, wakeTime);
    expect(running.screen, blockScreenOf(LocalDate(2026, 12, 28)));

    await container.closeInn();
    await pumpEventQueue();
    expect(container.read(nightBlockingProvider), NightBlocking.off);
    expect(await container.phone.activePlan(), isNull);
  });

  test('writes attempts into the night at once, each one once', () async {
    final container = await start();
    await container.openInn();
    await settled(container);

    now = bedtime.add(const Duration(hours: 1));
    container.phone.openApp(reels);
    await pumpEventQueue();
    expect((await container.savedNight()).events, [BlockedAppOpened(now)]);

    final first = now;
    now = bedtime.add(const Duration(hours: 2));
    container.phone.openApp(reels);
    await settled(container);
    await settled(container);
    expect((await container.savedNight()).events, [
      BlockedAppOpened(first),
      BlockedAppOpened(now),
    ]);
  });

  test('catches up after the app was killed', () async {
    final container = await start();
    await container.openInn();
    await settled(container);
    // The phone goes on while the provider is gone.
    container.phone.openApp(reels);
    await container.closeInn();
    container.invalidate(nightBlockingProvider);

    expect(await settled(container), NightBlocking.off);
    final night = await container.savedNight();
    expect(night.isOpen, isFalse);
    expect(night.slips, 1);
  });

  test('takes over a plan that still runs', () async {
    final container = await start();
    await container.openInn();
    await settled(container);
    final running = await container.phone.activePlan();

    container.invalidate(nightBlockingProvider);
    expect(await settled(container), NightBlocking.on);
    expect(await container.phone.activePlan(), same(running));
  });

  test('stops a plan whose night is over', () async {
    final container = await start();
    await container.openInn();
    await settled(container);
    final old = (await container.phone.activePlan())!;
    await container.closeInn();
    await settled(container);
    await container.phone.start(old);

    expect(await settled(container), NightBlocking.off);
    expect(await container.phone.activePlan(), isNull);
  });

  group('the night after an emergency unlock', () {
    DateTime at(int hours, [int minutes = 0]) =>
        bedtime.add(Duration(hours: hours, minutes: minutes));

    test('leaves out the time in chosen apps, but only that', () async {
      final container = await start();
      await container.openInn();
      await settled(container);
      now = at(1);
      await container.read(nightBlockingProvider.notifier).emergencyUnlock();
      container.phone
        ..useApp(reels, from: at(1), to: at(4))
        ..useApp(chirps, from: at(4), to: at(5))
        // After the night, which is none of the inn's business.
        ..useApp(reels, from: at(8), to: at(20));
      now = at(7);
      await settled(container);
      expect((await container.savedNight()).timeInApps, Duration.zero);

      now = at(8);
      await container.closeInn();
      await settled(container);
      await settled(container);
      final night = await container.savedNight();
      expect(night.events, [EmergencyUnlocked(at(1)), AppsUsed(at(1), at(4))]);
      expect(night.timeAsleep, const Duration(hours: 5));
      expect(night.slips, 0);
    });

    test('goes on when the user goes back to sleep', () async {
      final container = await start();
      await container.openInn();
      await settled(container);
      now = at(1);
      await container.read(nightBlockingProvider.notifier).emergencyUnlock();
      container.phone.useApp(reels, from: at(1), to: at(2));
      now = at(3);
      await container.closeInn();
      await settled(container);
      await container.openInn(id: 'ignored');
      await settled(container);
      expect(container.read(nightBlockingProvider), NightBlocking.unlocked);
      container.phone.useApp(reels, from: at(4), to: at(5));
      now = at(8);
      await container.closeInn();
      await settled(container);
      expect(
        (await container.savedNight()).timeInApps,
        const Duration(hours: 2),
      );
    });

    test('looks at the apps of that night, whatever is chosen now', () async {
      final container = await start();
      await container.openInn();
      await settled(container);
      now = at(1);
      await container.read(nightBlockingProvider.notifier).emergencyUnlock();
      // One was blocked and is not chosen any more, the other never was.
      await container.read(chosenAppsProvider.notifier).set([chirps]);
      container.phone
        ..useApp(reels, from: at(1), to: at(4))
        ..useApp(chirps, from: at(4), to: at(6));
      now = at(8);
      await container.closeInn();
      // The app may have been stopped meanwhile.
      container.invalidate(nightBlockingProvider);
      await settled(container);
      expect((await container.savedNight()).events, [
        EmergencyUnlocked(at(1)),
        AppsUsed(at(1), at(4)),
      ]);
    });

    test('forgets which apps were blocked once it is settled', () async {
      final container = await start();
      Object? kept() =>
          container.read(settingsStoreProvider).read('blocking.nights');
      await container.openInn();
      await settled(container);
      expect(kept(), ['night-1 $reels']);
      now = at(8);
      await container.closeInn();
      await settled(container);
      expect(kept(), ['night-1 $reels']);
      await container.read(nightBlockingProvider.notifier).forgetApps('other');
      expect(kept(), ['night-1 $reels']);
      await container
          .read(nightBlockingProvider.notifier)
          .forgetApps('night-1');
      expect(kept(), isEmpty);
    });

    test('forgets the apps of a discarded night', () async {
      final container = await start();
      await container.openInn();
      await settled(container);
      await container.read(nightRepositoryProvider).discard('night-1');
      await settled(container);
      expect(
        container.read(settingsStoreProvider).read('blocking.nights'),
        isEmpty,
      );
    });

    test('is not looked at without an unlock', () async {
      final container = await start();
      await container.openInn();
      await settled(container);
      container.phone.useApp(reels, from: at(1), to: at(4));
      now = at(8);
      await container.closeInn();
      await settled(container);
      expect((await container.savedNight()).events, isEmpty);
    });

    test('counts in full if the phone cannot tell', () async {
      final errors = collectErrors();
      final phone = BrokenAppBlocker(now: () => now)..broken.add('timeInApps');
      final container = await createFailingContainer(phone: phone);
      await container.openInn();
      await settled(container);
      await container.read(nightBlockingProvider.notifier).emergencyUnlock();
      now = at(8);
      await container.closeInn();
      expect(await settled(container), NightBlocking.off);
      final night = await container.savedNight();
      expect(night.events, [EmergencyUnlocked(bedtime)]);
      expect(night.timeAsleep, const Duration(hours: 8));
      expect(errors, isNotEmpty);
    });
  });

  group('emergency unlock', () {
    Future<void> expectUnlockedForGood(ProviderContainer container) async {
      expect(await settled(container), NightBlocking.unlocked);
      expect(container.phone.openApp(reels), isFalse);
      expect((await container.savedNight()).slips, 0);

      // Neither a restart nor going back to sleep locks the user out again.
      container.invalidate(nightBlockingProvider);
      expect(await settled(container), NightBlocking.unlocked);
      now = now.add(const Duration(minutes: 5));
      await container.closeInn();
      expect(await settled(container), NightBlocking.off);
      await container.openInn(id: 'ignored');
      expect(await settled(container), NightBlocking.unlocked);
      expect(await container.phone.activePlan(), isNull);
    }

    test('in the app', () async {
      final container = await start();
      await container.openInn();
      await settled(container);
      await container.read(nightBlockingProvider.notifier).emergencyUnlock();
      await expectUnlockedForGood(container);
    });

    test('on the block screen', () async {
      final container = await start();
      await container.openInn();
      await settled(container);
      await container.phone.emergencyUnlock();
      await expectUnlockedForGood(container);
    });

    for (final inTheApp in [true, false]) {
      final place = inTheApp ? 'in the app' : 'on the block screen';
      test('$place is counted once, without anything about it', () async {
        final analytics = FakeTelemetryService<AnalyticsEvent>();
        final container = await createBlockingContainer(
          now: () => now,
          analytics: analytics,
        );
        await container.openInn();
        await settled(container);
        container.phone.openApp(reels);
        await settled(container);
        if (inTheApp) {
          final blocking = container.read(nightBlockingProvider.notifier);
          await blocking.emergencyUnlock();
          await blocking.emergencyUnlock();
        } else {
          await container.phone.emergencyUnlock();
        }
        await settled(container);
        // After a restart, the phone tells the app about it again.
        container.invalidate(nightBlockingProvider);
        await settled(container);

        expect(analytics.sent, const [
          AnalyticsEvent.appOpened(),
          AnalyticsEvent.emergencyUnlockUsed(),
        ]);
      });
    }

    test('does not count for the next night', () async {
      final container = await start();
      await container.openInn();
      await settled(container);
      await container.phone.emergencyUnlock();
      await settled(container);
      await container.closeInn();

      now = bedtime.add(const Duration(days: 1));
      await container.openInn(id: 'night-2', days: 1);
      expect(await settled(container), NightBlocking.on);
    });
  });

  test('says why nothing is blocked', () async {
    final container = await start(chosen: []);
    await container.openInn();
    expect(await settled(container), NightBlocking.nothingChosen);

    await container.read(chosenAppsProvider.notifier).set(['com.gone']);
    expect(await settled(container), NightBlocking.nothingChosen);

    await container.read(chosenAppsProvider.notifier).set([reels]);
    container.phone.startProblem = BlockingStart.unsupported;
    expect(await settled(container), NightBlocking.unsupported);
  });

  test('starts when the user comes back from granting access', () async {
    final container = await start();
    container.phone.granted.clear();
    await container.openInn();
    expect(await settled(container), NightBlocking.permissionMissing);

    container.phone.granted.addAll(BlockingPermission.values);
    binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await pumpEventQueue();
    expect(container.read(nightBlockingProvider), NightBlocking.on);
  });

  test('a new choice waits for the next night', () async {
    final container = await start();
    await container.openInn();
    await settled(container);
    await container.read(chosenAppsProvider.notifier).set([chirps]);
    await settled(container);
    expect(container.phone.openApp(reels), isTrue);
    expect(container.phone.openApp(chirps), isFalse);
  });

  test('blocks nothing after the planned morning', () async {
    final container = await start();
    await container.openInn();
    await settled(container);
    now = wakeTime;
    expect(await settled(container), NightBlocking.off);
  });

  test('a night from a wrong clock does not keep apps closed', () async {
    now = bedtime.add(const Duration(days: 300));
    final container = await start();
    await container.openInn(days: 300);
    expect(await settled(container), NightBlocking.on);

    now = bedtime;
    expect(await settled(container), NightBlocking.off);
    expect(await container.phone.activePlan(), isNull);
  });

  group('when something fails', () {
    late BrokenAppBlocker phone;
    late ProviderContainer container;
    late List<Object> errors;

    /// Blocking runs, and nothing has failed yet.
    setUp(() async {
      phone = BrokenAppBlocker(now: () => now);
      container = await createFailingContainer(phone: phone);
      await container.openInn();
      expect(await settled(container), NightBlocking.on);
      errors = collectErrors();
    });

    Future<bool> unlock() =>
        container.read(nightBlockingProvider.notifier).emergencyUnlock();

    Future<void> breakNights() => container
        .read(databaseProvider)
        .customStatement(
          'CREATE TRIGGER full BEFORE INSERT ON night_events '
          "BEGIN SELECT RAISE(ABORT, 'full'); END",
        );

    test('an unlock holds if the phone lost its plan', () async {
      await phone.stop();
      expect(await unlock(), isTrue);
      expect(await settled(container), NightBlocking.unlocked);
      container.invalidate(nightBlockingProvider);
      expect(await settled(container), NightBlocking.unlocked);
      expect(phone.openApp(reels), isFalse);
      expect((await container.savedNight()).events, [EmergencyUnlocked(now)]);
    });

    test('an unlock holds if it comes while the phone starts', () async {
      await phone.stop();
      late Future<bool> unlocked;
      phone.whileStarting = () async {
        unlocked = unlock();
        await pumpEventQueue();
      };
      expect(await settled(container), NightBlocking.unlocked);
      expect(await unlocked, isTrue);
      expect(await phone.activePlan(), isNull);
      expect((await container.savedNight()).events, [EmergencyUnlocked(now)]);
    });

    for (final refuses in [false, true]) {
      test('an unlock holds after the clock was set back, '
          '${refuses ? 'refused by the phone' : 'without a plan'}', () async {
        now = now.subtract(const Duration(minutes: 10));
        if (refuses) {
          phone.broken.add('emergencyUnlock');
        } else {
          await phone.stop();
        }
        expect(await unlock(), isTrue);
        expect(await settled(container), NightBlocking.unlocked);
        expect(phone.openApp(reels), isFalse);
        expect((await container.savedNight()).events, [EmergencyUnlocked(now)]);
      });
    }

    test('an unlock is saved in a night that closes right after', () async {
      await phone.stop();
      final unlocked = unlock();
      await container.closeInn();
      expect(await unlocked, isTrue);
      expect(await settled(container), NightBlocking.off);

      now = now.add(const Duration(minutes: 5));
      await container.openInn(id: 'ignored');
      expect(await settled(container), NightBlocking.unlocked);
      expect(phone.openApp(reels), isFalse);
    });

    test('an unlock holds in a night closed before it was saved', () async {
      await breakNights();
      await phone.stop();
      await unlock();
      await container.closeInn();
      expect(await settled(container), NightBlocking.off);
      await container.openInn(id: 'ignored');
      expect(await settled(container), NightBlocking.unlocked);
    });

    test('an unlock holds if it cannot be saved', () async {
      await breakNights();
      await phone.stop();
      expect(await unlock(), isTrue);
      expect(await settled(container), NightBlocking.unlocked);
      expect(await settled(container), NightBlocking.unlocked);
      expect(phone.openApp(reels), isFalse);
      expect(errors, isNotEmpty);
    });

    test('an unlock holds if the events cannot be read', () async {
      phone.broken.add('events');
      expect(await unlock(), isTrue);
      expect(await settled(container), NightBlocking.unlocked);

      // The phone noted it too, but it is one unlock.
      phone.broken.clear();
      expect(await settled(container), NightBlocking.unlocked);
      expect((await container.savedNight()).events, hasLength(1));
    });

    test('an unlock stops the plan if the phone refuses it', () async {
      phone.broken.add('emergencyUnlock');
      expect(await unlock(), isTrue);
      expect(phone.openApp(reels), isFalse);
      expect(container.read(nightBlockingProvider), NightBlocking.unlocked);
    });

    test('an unlock does not claim to work if nothing does', () async {
      phone.broken.addAll(['emergencyUnlock', 'stop']);
      expect(await unlock(), isFalse);
      expect(container.read(nightBlockingProvider).canUnlock, isTrue);
    });

    test('a pending unlock does not count for the next night', () async {
      phone.broken.addAll(['emergencyUnlock', 'stop']);
      await unlock();
      phone.broken.clear();
      now = bedtime.add(const Duration(days: 1));
      await container.closeInn();
      await container.openInn(id: 'night-2', days: 1);
      expect(await settled(container), NightBlocking.on);
    });

    test('a running plan can be unlocked after a restart', () async {
      phone.broken.add('events');
      container.invalidate(nightBlockingProvider);
      expect(await settled(container), NightBlocking.on);

      phone.broken.add('activePlan');
      container.invalidate(nightBlockingProvider);
      expect((await settled(container)).canUnlock, isTrue);
      expect(errors, isNotEmpty);
    });

    test('closing the inn still opens the apps', () async {
      phone.broken.add('events');
      await container.closeInn();
      expect(await settled(container), NightBlocking.off);
      expect(await phone.activePlan(), isNull);
      expect(errors, isNotEmpty);
    });

    test('does not start while there may be an unread unlock', () async {
      await phone.stop();
      phone.broken.add('events');
      expect(await settled(container), NightBlocking.unknown);
      expect(await phone.activePlan(), isNull);

      phone.broken.clear();
      expect(await settled(container), NightBlocking.on);
    });

    test('keeps events that could not be saved in the night', () async {
      Future<bool> delete() => container
          .read(nightBlockingProvider.notifier)
          .deleteEvents(['night-1']);
      await breakNights();
      phone.openApp(reels);
      // Too late for the opening to be what led to the unlock.
      now = now.add(const Duration(minutes: 5));
      await phone.emergencyUnlock();
      expect(await delete(), isFalse);
      expect(await phone.events('night-1'), hasLength(2));

      await container
          .read(databaseProvider)
          .customStatement('DROP TRIGGER full');
      expect(await delete(), isTrue);
      expect(await phone.events('night-1'), isEmpty);
      expect((await container.savedNight()).slips, 1);
      expect(await settled(container), NightBlocking.unlocked);
    });
  });

  test('forgets the events of a discarded night', () async {
    final container = await start();
    await container.openInn();
    await settled(container);
    container.phone.openApp(reels);
    await settled(container);
    await container.read(nightRepositoryProvider).discard('night-1');
    expect(await settled(container), NightBlocking.off);
    expect(await container.phone.events('night-1'), isEmpty);
  });

  test('app names never reach the database', () async {
    final container = await start();
    await container.openInn();
    await settled(container);
    container.phone.openApp(reels);
    await settled(container);

    final db = container.read(databaseProvider);
    for (final table in db.allTables) {
      final rows = await db
          .customSelect('SELECT * FROM "${table.actualTableName}"')
          .get();
      for (final row in rows) {
        expect('${row.data}', isNot(contains(reels)));
      }
    }
  });

  test('the block screen says something else the next night', () {
    final screens = [
      for (var day = 0; day < 14; day++)
        blockScreenOf(LocalDate(2026, 12, 28).addDays(day)),
    ];
    for (var day = 1; day < screens.length; day++) {
      expect(screens[day].title, isNot(screens[day - 1].title));
    }
    // A phone whose clock is far off.
    expect(blockScreenOf(LocalDate(1970, 1, 1)).title, isNotEmpty);
  });
}
