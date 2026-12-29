import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ni_alarm/ni_alarm.dart' show AlarmPhase;
import 'package:ni_alarm/ni_alarm_fake.dart';
import 'package:ni_blocking/ni_blocking_fake.dart';
import 'package:ni_night/ni_night.dart' show MicrophonePermission, SoundKind;
import 'package:ni_night/ni_night_fake.dart';
import 'package:ni_speech/ni_speech_fake.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/night/night_result.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/recording/recording_repository.dart';
import 'package:night_inn/domain/balance/balance.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/quest/quest.dart';
import 'package:night_inn/domain/recording/sound_clip.dart' show SoundClip;
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/domain/time/wall_time.dart';
import 'package:night_inn/features/alarm/alarm.dart';
import 'package:night_inn/features/blocking/blocking.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/morning/sleep_talk.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/quests/quest_providers.dart';
import 'package:night_inn/features/recording/recording.dart';
import 'package:night_inn/features/sleep/sleep.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../support/app_harness.dart';

/// Two weeks of the whole app without its screens, with a phone that restarts
/// it every day: good nights with quests and sleep talk, one full of scrolling,
/// and one without the app.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('two weeks of nights fill the inn and keep the streak', () async {
    final errors = <FlutterErrorDetails>[];
    final usual = FlutterError.onError;
    FlutterError.onError = errors.add;
    addTearDown(() => FlutterError.onError = usual);

    var now = DateTime(2027, 1, 4, 12);
    final folder = Directory.systemTemp.createTempSync('two_weeks');
    addTearDown(() => folder.deleteSync(recursive: true));
    AppDatabase? database;
    late ProviderContainer app;
    late FakeNightRecorder recorder;
    Future<void> start() async {
      var preferences = <String, Object>{
        'onboarding.done': true,
        'blocking.apps': ['com.example.reels'],
      };
      if (database != null) {
        app.dispose();
        preferences = (await SharedPreferencesAsync().getAll()).cast();
      }
      app = await createTestContainer(
        now: () => now.toUtc(),
        database: database,
        preferences: preferences,
        overrides: [
          recordingRepositoryProvider.overrideWith(
            (ref) => RecordingRepository(ref.watch(databaseProvider), folder),
          ),
        ],
        newId: () => 'id-${_ids++}',
      );
      database = app.read(databaseProvider);
      recorder = app.read(nightRecorderProvider) as FakeNightRecorder
        ..clipFolder = folder.path
        ..permission = MicrophonePermission.granted;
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

    await app.read(nightRecordingProvider.notifier).turnOn();

    final collected = <DailyQuest>[];

    /// Starts the app on the day, sleeps until the alarm, and collects what
    /// the day's quests pay. Opens a blocked app [slips] times on the way, and
    /// talks if there is something to [say].
    Future<NightRecord> sleep(int day, {int slips = 0, String? say}) async {
      now = DateTime(2027, 1, 4 + day, 12);
      await start();
      final date = LocalDate(2027, 1, 4).addDays(day);
      final quests = app.read(questRepositoryProvider);
      await _until(() async => (await quests.loadDay(date)).isNotEmpty);

      now = DateTime(2027, 1, 4 + day, 22, 55);
      final night = await app.read(nightKeeperProvider).open();
      await _until(
        () async =>
            app.read(nightBlockingProvider) == NightBlocking.on &&
            app.read(nightRecordingProvider) == RecordingStatus.recording &&
            app.read(alarmStatusProvider).value?.phase == AlarmPhase.scheduled,
      );
      final blocker = app.read(appBlockerProvider) as FakeAppBlocker;
      for (var i = 0; i < slips; i++) {
        now = DateTime(2027, 1, 5 + day, 0, 10 * i);
        expect(blocker.openApp('com.example.reels'), isTrue);
      }
      if (say != null) {
        now = DateTime(2027, 1, 5 + day, 3);
        final clip = recorder.hear(SoundKind.speech)!.clipPath!;
        // Four seconds of silence, in the format of the recorder.
        File(clip).writeAsBytesSync(List.filled(44 + 4 * 32000, 0));
        (app.read(speechToTextProvider) as FakeSpeechToText).texts[clip] = say;
      }
      now = DateTime(2027, 1, 5 + day, 7, 1);
      await (app.read(gentleAlarmProvider) as FakeGentleAlarm).stop();
      final nights = app.read(nightRepositoryProvider);
      await _until(() async => (await nights.load(night.id))?.result != null);
      final record = (await nights.load(night.id))!;

      if (record.result!.grade.isGood) {
        // Each day has a quest for the night, which a good one always fulfils.
        await _until(
          () async =>
              (await quests.loadDay(date)).any((quest) => quest.isComplete),
        );
      }
      final master = app.read(questMasterProvider);
      for (final quest in await quests.loadDay(date)) {
        expect(await master.collect(quest), quest.isComplete);
        // Twice, as after a double tap.
        expect(await master.collect(quest), isFalse);
        if (quest.isComplete) collected.add(quest);
      }
      return record;
    }

    // A week of good nights earns a spare candle.
    final results = <NightRecord>[];
    for (var day = 0; day < 7; day++) {
      results.add(await sleep(day));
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
    for (var day = 9; day < 13; day++) {
      results.add(await sleep(day));
    }
    final talk = await sleep(13, say: 'More soup, please.');
    results
      ..add(rough)
      ..add(talk);
    streak = await app.read(streakRepositoryProvider).load();
    expect((streak.current, streak.best, streak.candles), (12, 12, 0));

    // The words wait in the morning, until the user deletes all recordings.
    final clips = app.read(recordingRepositoryProvider);
    app.listen(sleepTalkProvider(talk.night.id), (_, _) {});
    List<SoundClip>? heard() =>
        app.read(sleepTalkProvider(talk.night.id)).value;
    await _until(() async => heard()?.firstOrNull?.transcript != null);
    expect(heard()!.single.transcript, 'More soup, please.');
    expect(folder.listSync(), hasLength(1));
    expect(await app.read(nightRecordingProvider.notifier).deleteAll(), isTrue);
    await _until(() async => heard()!.isEmpty);
    expect(await clips.loadAll(), isEmpty);
    expect(await recorder.sounds(talk.night.id), isEmpty);
    expect(folder.listSync(), isEmpty);

    // Every coin and every visit is in the books exactly once.
    final history = await app
        .read(walletRepositoryProvider)
        .loadHistory(limit: 1000);
    List<int> paid(CoinReason reason) => [
      for (final entry in history)
        if (entry.reason == reason) entry.amount,
    ];
    expect(
      paid(CoinReason.night),
      unorderedEquals([for (final record in results) record.result!.coins]),
    );
    expect(collected.length, greaterThanOrEqualTo(12));
    expect(
      paid(CoinReason.quest),
      unorderedEquals([for (final quest in collected) quest.reward]),
    );
    final wallet = await app.read(walletRepositoryProvider).load();
    expect(wallet.coins, history.fold(0, (sum, entry) => sum + entry.amount));

    final visits = <String, int>{};
    for (final record in results) {
      for (final guest in record.result!.guestIds) {
        visits[guest] = (visits[guest] ?? 0) + 1;
      }
    }
    final book = await app.read(guestBookRepositoryProvider).load();
    expect({
      for (final entry in book.entries.values) entry.guestId: entry.visits,
    }, visits);
    expect(visits.length, greaterThan(5));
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
