import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ni_blocking/ni_blocking.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/features/blocking/block_screen_content.dart';
import 'package:night_inn/features/blocking/blocking.dart';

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

  test('a failure is reported, does not throw, and is not for good', () async {
    final phone = BrokenAppBlocker(now: () => now)..isBroken = false;
    final container = await createFailingContainer(phone: phone);
    await settled(container);
    final reported = <Object>[];
    final report = FlutterError.onError;
    FlutterError.onError = (details) => reported.add(details.exception);
    addTearDown(() => FlutterError.onError = report);

    phone.isBroken = true;
    await container.openInn();
    expect(await settled(container), NightBlocking.off);
    expect(reported, isNotEmpty);

    phone.isBroken = false;
    expect(await settled(container), NightBlocking.on);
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
