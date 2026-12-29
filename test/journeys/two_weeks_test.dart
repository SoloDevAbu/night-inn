import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ni_alarm/ni_alarm.dart' show AlarmPhase;
import 'package:ni_alarm/ni_alarm_fake.dart';
import 'package:ni_blocking/ni_blocking_fake.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/night/night_result.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/balance/balance.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/domain/time/wall_time.dart';
import 'package:night_inn/features/alarm/alarm.dart';
import 'package:night_inn/features/blocking/blocking.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/sleep/sleep.dart';

import '../support/app_harness.dart';

/// Two weeks of the whole app without its screens, with a phone that restarts
/// it every day: good nights, one full of scrolling, and one without the app.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('two weeks of nights fill the inn and keep the streak', () async {
    final errors = <FlutterErrorDetails>[];
    final usual = FlutterError.onError;
    FlutterError.onError = errors.add;
    addTearDown(() => FlutterError.onError = usual);

    var now = DateTime(2027, 1, 4, 12);
    AppDatabase? database;
    late ProviderContainer app;
    Future<void> start() async {
      if (database != null) app.dispose();
      app = await createTestContainer(
        now: () => now.toUtc(),
        database: database,
        preferences: {
          'onboarding.done': true,
          'blocking.apps': ['com.example.reels'],
        },
        newId: () => 'id-${_ids++}',
      );
      database = app.read(databaseProvider);
      await _until(
        () async => await app.read(innRepositoryProvider).load() != null,
      );
    }

    await start();
    await app
        .read(scheduleRepositoryProvider)
        .save(
          SleepSchedule.everyDay(
            SleepPlan(bedtime: WallTime(23, 0), wakeTime: WallTime(7, 0)),
          ),
        );

    /// Sleeps until the alarm, and opens a blocked app [slips] times.
    Future<NightRecord> sleep(int day, {int slips = 0}) async {
      now = DateTime(2027, 1, 4 + day, 22, 55);
      final night = await app.read(nightKeeperProvider).open();
      await _until(
        () async =>
            app.read(nightBlockingProvider) == NightBlocking.on &&
            app.read(alarmStatusProvider).value?.phase == AlarmPhase.scheduled,
      );
      final blocker = app.read(appBlockerProvider) as FakeAppBlocker;
      for (var i = 0; i < slips; i++) {
        now = DateTime(2027, 1, 5 + day, 0, 10 * i);
        expect(blocker.openApp('com.example.reels'), isTrue);
      }
      now = DateTime(2027, 1, 5 + day, 7, 1);
      await (app.read(gentleAlarmProvider) as FakeGentleAlarm).stop();
      final nights = app.read(nightRepositoryProvider);
      await _until(() async => (await nights.load(night.id))?.result != null);
      return (await nights.load(night.id))!;
    }

    // A week of good nights earns a spare candle.
    final results = <NightRecord>[];
    for (var day = 0; day < 7; day++) {
      results.add(await sleep(day));
      await start();
    }
    for (final record in results) {
      expect(record.result!.grade, NightGrade.wonderful);
      expect(record.result!.guestIds, isNotEmpty);
      expect(record.night.slips, 0);
    }
    var streak = await app.read(streakRepositoryProvider).load();
    expect((streak.current, streak.candles), (7, 1));

    // One night of scrolling brings monsters, and changes no streak.
    final rough = await sleep(7, slips: Balance.slipsForRough);
    expect(rough.night.slips, Balance.slipsForRough);
    expect(rough.result!.grade, NightGrade.rough);
    expect(
      await app.read(nightRepositoryProvider).loadAttacks(rough.night.id),
      hasLength(Balance.slipsForRough),
    );
    streak = await app.read(streakRepositoryProvider).load();
    expect((streak.current, streak.candles), (7, 1));

    // The coins of the first week pay for the repairs.
    now = DateTime(2027, 1, 12, 12);
    await start();
    final inns = app.read(innRepositoryProvider);
    final builder = app.read(innBuilderProvider);
    final damaged = [
      for (final area in (await inns.load())!.areas.values)
        if (area.damage > 0) area.id,
    ];
    expect(damaged, isNotEmpty);
    for (final area in damaged) {
      await builder.repair(area);
    }
    expect(
      (await inns.load())!.areas.values.map((area) => area.damage),
      everyElement(0),
    );

    // The ninth night passes without the app, and the candle pays for it.
    for (var day = 9; day < 14; day++) {
      await sleep(day);
      await start();
    }
    streak = await app.read(streakRepositoryProvider).load();
    expect((streak.current, streak.best, streak.candles), (12, 12, 0));

    // Every guest and coin is in the books exactly once.
    final history = await app
        .read(walletRepositoryProvider)
        .loadHistory(limit: 1000);
    final wallet = await app.read(walletRepositoryProvider).load();
    expect(wallet.coins, history.fold(0, (sum, entry) => sum + entry.amount));
    expect(wallet.coins, isPositive);
    final nights = [
      for (final entry in history)
        if (entry.reason.name == 'night') entry,
    ];
    expect(nights, hasLength(13));
    final book = await app.read(guestBookRepositoryProvider).load();
    expect(book.entries.length, greaterThan(5));
    expect(errors, isEmpty);
  });
}

var _ids = 0;

Future<void> _until(Future<bool> Function() isDone) async {
  for (var i = 0; i < 500; i++) {
    if (await isDone()) return;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  fail('Waited too long');
}
