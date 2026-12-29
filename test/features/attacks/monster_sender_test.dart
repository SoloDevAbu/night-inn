import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ni_blocking/ni_blocking_fake.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/balance/balance.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/features/attacks/attacks.dart';
import 'package:night_inn/features/blocking/blocking.dart';
import 'package:night_inn/features/native/native.dart';

import '../../domain/support.dart';
import '../blocking/support.dart' show reels;
import 'support.dart';

class _UnknownBlocking extends NightBlockingNotifier {
  @override
  NightBlocking build() => NightBlocking.unknown;

  @override
  Future<void> sync() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final bedtime = plannedNight().bedtime;
  late DateTime now;
  setUp(() => now = bedtime);

  MonsterSender startSender(ProviderContainer container) {
    container.listen(monsterSenderProvider, (_, _) {});
    return container.read(monsterSenderProvider);
  }

  Future<void> catchUp(MonsterSender sender) async {
    await pumpEventQueue();
    await sender.send();
  }

  test('an opened app brings a monster, once', () async {
    final container = await attacksContainer(
      now: () => now,
      night: openNight(),
    );
    final sender = startSender(container);
    await container.add(BlockedAppOpened(now));
    now = now.add(const Duration(minutes: 1));
    await catchUp(sender);
    await catchUp(sender);
    expect(await container.attacks(), hasLength(1));
    expect(await container.damage(), Balance.firstAttackDamage);
  });

  test('a night full of openings does limited damage', () async {
    final container = await attacksContainer(
      now: () => now,
      night: openNight(),
    );
    final sender = startSender(container);
    for (var i = 0; i < 20; i++) {
      now = now.add(const Duration(minutes: 5));
      await container.add(BlockedAppOpened(now));
      now = now.add(const Duration(minutes: 1));
      await catchUp(sender);
    }
    expect(await container.attacks(), hasLength(20));
    expect(await container.damage(), Balance.maxNightDamage);
  });

  test('an emergency unlock brings none', () async {
    final container = await attacksContainer(
      now: () => now,
      night: openNight(),
    );
    final sender = startSender(container);
    // To get to the button on the block screen.
    await container.add(BlockedAppOpened(now));
    await catchUp(sender);
    now = now.add(const Duration(seconds: 10));
    await container.add(EmergencyUnlocked(now));
    now = now.add(const Duration(minutes: 5));
    await container.add(BlockedAppOpened(now));
    now = now.add(const Duration(minutes: 5));
    await catchUp(sender);
    expect(await container.attacks(), isEmpty);
    expect(await container.damage(), 0);
  });

  test('an old opening waits for a fresh one', () async {
    final container = await attacksContainer(
      now: () => now,
      night: openNight(),
    );
    await container.add(BlockedAppOpened(now));
    now = now.add(const Duration(minutes: 10));
    await container.add(BlockedAppOpened(now));
    now = now.add(Night.unlockGrace);
    final sender = startSender(container);
    await catchUp(sender);
    expect(await container.attacks(), isEmpty);

    // Right at the limit.
    await container.add(EmergencyUnlocked(now));
    await catchUp(sender);
    expect(await container.attacks(), hasLength(1));
  });

  test('hears of an unlock that only the phone knows', () async {
    final container = await attacksContainer(
      now: () => now,
      night: openNight(),
    );
    await container.read(chosenAppsProvider.notifier).set([reels]);
    final phone = container.read(appBlockerProvider) as FakeAppBlocker;
    container.listen(nightBlockingProvider, (_, _) {});
    await pumpEventQueue();
    expect(phone.openApp(reels), isTrue);
    await phone.emergencyUnlock();
    // Only the opening made it into the night before the app was killed.
    await container
        .read(nightRepositoryProvider)
        .change(
          nightId,
          (night) => Night(
            id: night.id,
            plan: night.plan,
            stretches: night.stretches,
            events: [BlockedAppOpened(now)],
          ),
        );
    now = now.add(const Duration(minutes: 5));
    await catchUp(startSender(container));
    expect(await container.attacks(), isEmpty);
  });

  test('openings before the unlock still count', () async {
    final container = await attacksContainer(
      now: () => now,
      night: openNight(),
    );
    final sender = startSender(container);
    await container.add(BlockedAppOpened(now));
    now = now.add(const Duration(minutes: 5));
    await container.add(EmergencyUnlocked(now));
    await catchUp(sender);
    expect(await container.attacks(), hasLength(1));
  });

  testWidgets('the monster comes by itself after half a minute', (
    tester,
  ) async {
    final container = await attacksContainer(
      now: () => now,
      night: openNight(),
    );
    startSender(container);
    await tester.pump();
    await container.add(BlockedAppOpened(now));
    await tester.pump();
    now = now.add(const Duration(seconds: 29));
    await tester.pump(const Duration(seconds: 29));
    await tester.pump();
    expect(await container.attacks(), isEmpty);
    now = now.add(const Duration(seconds: 3));
    await tester.pump(const Duration(seconds: 3));
    await tester.pump();
    expect(await container.attacks(), hasLength(1));
  });

  test('catches up when the app starts and when it comes back', () async {
    final db = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    final container = await attacksContainer(
      now: () => now,
      night: openNight(),
      database: db,
    );
    await container.add(BlockedAppOpened(now));
    now = now.add(const Duration(hours: 1));
    startSender(container);
    await pumpEventQueue();
    expect(await container.attacks(), hasLength(1));

    await container.add(BlockedAppOpened(now));
    await pumpEventQueue();
    // The timer stood still while the phone slept.
    now = now.add(const Duration(hours: 1));
    WidgetsBinding.instance
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await pumpEventQueue();
    expect(await container.attacks(), hasLength(2));
  });

  test('does not wait for ever after the clock was set back', () async {
    final container = await attacksContainer(
      now: () => now,
      night: openNight(),
    );
    final sender = startSender(container);
    await container.add(BlockedAppOpened(now.add(const Duration(minutes: 50))));
    await catchUp(sender);
    expect(await container.attacks(), hasLength(1));
  });

  test('an unlock brings none if the clock steps back a little', () async {
    final container = await attacksContainer(
      now: () => now,
      night: openNight(),
    );
    final sender = startSender(container);
    await container.add(BlockedAppOpened(now));
    now = now.subtract(const Duration(seconds: 5));
    await catchUp(sender);
    expect(await container.attacks(), isEmpty);
    now = now.add(const Duration(seconds: 10));
    await container.add(EmergencyUnlocked(now));
    now = now.add(const Duration(minutes: 5));
    await catchUp(sender);
    expect(await container.attacks(), isEmpty);
  });

  test('an unlock that cannot be saved brings none', () async {
    final container = await attacksContainer(
      now: () => now,
      night: openNight(),
    );
    final errors = <FlutterErrorDetails>[];
    final before = FlutterError.onError;
    FlutterError.onError = errors.add;
    addTearDown(() => FlutterError.onError = before);
    final db = container.read(databaseProvider);
    container.listen(nightBlockingProvider, (_, _) {});
    await container.add(BlockedAppOpened(now));
    await pumpEventQueue();
    await db.customStatement(
      'CREATE TRIGGER full BEFORE INSERT ON night_events '
      "WHEN NEW.kind = 'emergencyUnlocked' "
      "BEGIN SELECT RAISE(ABORT, 'disk full'); END",
    );
    now = now.add(const Duration(seconds: 10));
    await container.read(nightBlockingProvider.notifier).emergencyUnlock();
    now = now.add(const Duration(minutes: 5));
    final sender = startSender(container);
    await catchUp(sender);
    expect(errors, isNotEmpty);
    expect(container.read(nightBlockingProvider), NightBlocking.unlocked);
    expect(await container.attacks(), isEmpty);

    await db.customStatement('DROP TRIGGER full');
    await catchUp(sender);
    expect(await container.attacks(), isEmpty);
    final night = await container.read(nightRepositoryProvider).loadOpen();
    expect(night!.events.last, isA<EmergencyUnlocked>());
  });

  test('waits while nobody knows whether there was an unlock', () async {
    final container = await attacksContainer(
      now: () => now,
      night: openNight(),
      overrides: [nightBlockingProvider.overrideWith(_UnknownBlocking.new)],
    );
    await container.add(BlockedAppOpened(now));
    now = now.add(const Duration(minutes: 5));
    await catchUp(startSender(container));
    expect(await container.attacks(), isEmpty);
  });

  test('a night from a wrong clock leaves no damage', () async {
    final container = await attacksContainer(
      now: () => now,
      night: openNight(),
    );
    await container.add(BlockedAppOpened(now));
    now = now.subtract(const Duration(days: 2));
    await catchUp(startSender(container));
    expect(await container.attacks(), isEmpty);
  });

  test('a failure is reported, and the next try works', () async {
    final container = await attacksContainer(
      now: () => now,
      night: openNight(),
    );
    final errors = <FlutterErrorDetails>[];
    final before = FlutterError.onError;
    FlutterError.onError = errors.add;
    addTearDown(() => FlutterError.onError = before);
    final db = container.read(databaseProvider);
    await db.customStatement(
      'CREATE TRIGGER full BEFORE INSERT ON monster_attacks '
      "BEGIN SELECT RAISE(ABORT, 'disk full'); END",
    );
    final sender = startSender(container);
    await container.add(BlockedAppOpened(now));
    now = now.add(const Duration(minutes: 1));
    await catchUp(sender);
    expect(errors, isNotEmpty);
    expect(await container.damage(), 0, reason: 'saved together or not at all');

    await db.customStatement('DROP TRIGGER full');
    await catchUp(sender);
    expect(await container.attacks(), hasLength(1));
  });
}
