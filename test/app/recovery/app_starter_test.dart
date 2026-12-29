import 'dart:async';
import 'dart:io';

import 'package:drift/drift.dart' show Value;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ni_alarm/ni_alarm.dart';
import 'package:ni_alarm/ni_alarm_fake.dart';
import 'package:ni_blocking/ni_blocking.dart';
import 'package:ni_blocking/ni_blocking_fake.dart';
import 'package:ni_night/ni_night.dart';
import 'package:night_inn/app/recovery/app_starter.dart';
import 'package:night_inn/app/recovery/game_files.dart';
import 'package:night_inn/app/recovery/settings_file.dart';
import 'package:night_inn/app/recovery/start_log.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/night/night_repository.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/settings/settings_store.dart';
import 'package:night_inn/data/telemetry/telemetry.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
import 'package:night_inn/data/telemetry/telemetry_service.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/alarm/alarm.dart';
import 'package:night_inn/features/blocking/blocking.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:sqlite3/sqlite3.dart';

import 'support.dart';

final class _StuckBlocker extends FakeAppBlocker {
  new({required super.now});

  @override
  Future<void> stop() => throw PlatformException(code: 'stuck');
}

final class _Reports implements TelemetryService<CrashReport> {
  final sent = <CrashReport>[];

  @override
  Future<void> start() async {}

  @override
  Future<void> send(CrashReport item) async => sent.add(item);

  @override
  Future<void> stop() async {}
}

/// Does not say how it is while [isSilent].
final class _SilentAlarm extends FakeGentleAlarm {
  new({required super.now});

  bool isSilent = true;

  @override
  Stream<AlarmStatus> statuses() => isSilent
      ? Stream.error(PlatformException(code: 'silent'))
      : super.statuses();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<Running> running(AppStarter starter, Future<StartResult> start) async {
    final result = await start;
    expect(
      result,
      isA<Running>(),
      reason: result is Stuck ? result.problem.name : null,
    );
    final app = result as Running;
    // The providers finish what they began, or it would fail in the next test.
    addTearDown(() => starter.leave(app));
    return app;
  }

  Future<Stuck> stuck(Future<StartResult> start) async {
    final result = await start;
    if (result is Running) result.container.dispose();
    return result as Stuck;
  }

  /// Waits for work that providers do by themselves.
  Future<void> eventually(Future<bool> Function() isTrue) async {
    for (var i = 0; i < 100; i++) {
      if (await isTrue()) return;
      await Future<void>.delayed(const Duration(milliseconds: 20));
    }
    fail('It never happened');
  }

  Future<Inn?> innOf(Running app) =>
      app.container.read(innRepositoryProvider).load();

  Future<void> blockSomething(TestPhone phone) async {
    await phone.blocker.start(
      BlockingPlan(
        nightId: 'night-1',
        appIds: {(await phone.blocker.blockableApps()).first.id},
        until: wakeTime,
        screen: BlockScreen(
          title: '',
          message: '',
          closeLabel: '',
          unlockLabel: '',
        ),
        notice: BlockingNotice(title: '', message: '', actionLabel: ''),
      ),
    );
    expect(await phone.blocker.activePlan(), isNotNull);
  }

  AlarmPlan planFor(String nightId) => AlarmPlan(
    nightId: nightId,
    wakeAt: WallTime(2026, 12, 29, 6, 0),
    text: AlarmText(title: '', stopLabel: '', snoozeLabel: ''),
  );

  Future<void> setAlarm(TestPhone phone) =>
      phone.alarm.schedule(planFor('night-1'));

  test('a phone without an inn just starts', () async {
    final phone = TestPhone();
    final starter = phone.newStarter();
    final app = await running(starter, starter.start());
    await eventually(() async => await innOf(app) != null);
  });

  group('settings that cannot be read', () {
    final broken = PlatformException(code: 'CorruptionException');

    test('open the apps, keep the alarm and delete nothing', () async {
      final phone = TestPhone();
      await phone.live();
      await blockSomething(phone);
      await setAlarm(phone);

      final result = await stuck(
        phone.newStarter(openSettings: () async => throw broken).start(),
      );

      expect(result.problem, StartProblem.settings);
      expect(result.appsAreOpen, isTrue);
      expect(await phone.blocker.activePlan(), isNull);
      final status = await phone.alarm.statuses().first;
      expect(status.phase, AlarmPhase.scheduled);
      expect(await phone.setting('onboarding.done'), true);
      expect(phone.folders.database.existsSync(), isTrue);
    });

    test('say so if the apps could not be opened', () async {
      final phone = TestPhone();
      final starter = phone.newStarter(
        openSettings: () async => throw broken,
        blocker: _StuckBlocker(now: () => phone.now),
      );
      expect((await stuck(starter.start())).appsAreOpen, isFalse);
    });

    test('are made anew when the user wants that, and the inn stays', () async {
      final phone = TestPhone();
      await phone.live();
      final file = SettingsFile(phone.folders).file
        ..createSync(recursive: true);
      final starter = phone.newStarter(
        openSettings: () async =>
            file.existsSync() ? throw broken : await SettingsStore.open(),
      );
      await stuck(starter.start());
      expect(file.existsSync(), isTrue);

      final app = await running(starter, starter.startNewSettings());

      expect((await innOf(app))!.name, 'Bat Towers');
      expect(await phone.setting('account.signed_out'), true);
    });
  });

  test('new settings are finished by the next start after a kill', () async {
    final phone = TestPhone();
    await phone.live();
    // As if the app was killed right after it had deleted them.
    StartLog(phone.folder).wantNewSettings();
    TestPhone.setPreferences({});

    final starter = phone.newStarter();
    await running(starter, starter.start());

    expect(await phone.setting('account.signed_out'), true);
    expect(StartLog(phone.folder).wantsNewSettings, isFalse);
  });

  group('a damaged inn', () {
    test(
      'opens the apps and stops recording, and nothing is deleted',
      () async {
        final phone = TestPhone();
        await phone.live();
        await blockSomething(phone);
        await phone.recorder.start(
          RecordingPlan(
            nightId: 'night-1',
            until: wakeTime,
            maxClipBytes: 1000,
            notice: RecordingNotice(title: '', message: '', actionLabel: ''),
          ),
        );
        phone.damage();
        final before = phone.folders.database.readAsBytesSync();

        final result = await stuck(phone.newStarter().start());

        expect(result.problem, StartProblem.innDamaged);
        expect(result.copyMadeAt, isNull);
        expect(await phone.blocker.activePlan(), isNull);
        expect(await phone.recorder.activeNight(), isNull);
        expect(phone.folders.database.readAsBytesSync(), before);
      },
    );

    test('is noticed when it is no database at all', () async {
      final phone = TestPhone();
      phone.folders.database.writeAsStringSync('not a database ' * 100);
      final result = await stuck(phone.newStarter().start());
      expect(result.problem, StartProblem.innDamaged);
    });

    test('comes back from the copy, with its clip and without words', () async {
      final phone = TestPhone(
        preferences: {'sync.owner': 'me', 'sync.queued.inn': 'x'},
      );
      await phone.live();
      await phone.hearSomething();
      await GameFiles(phone.folders).copy();
      phone.damage();
      final starter = phone.newStarter();
      expect((await stuck(starter.start())).copyMadeAt, isNotNull);

      final app = await running(starter, starter.bringBackCopy());

      expect((await innOf(app))!.name, 'Bat Towers');
      final wallet = app.container.read(walletRepositoryProvider);
      expect((await wallet.load()).coins, 90);
      final clips = app.container.read(recordingRepositoryProvider);
      await eventually(() async => (await clips.loadAll()).isNotEmpty);
      final clip = (await clips.loadAll()).single;
      expect(clip.nightId, 'night-1');
      expect(clip.transcript, isNot(TestPhone.secret));
      // Or the older inn would replace the backup without a question.
      expect(await phone.setting('sync.owner'), '');
      expect(await phone.setting('sync.queued.inn'), '');
      // For the next time.
      expect(GameFiles(phone.folders).copyMadeAt, isNotNull);
    });

    test('that is gone or empty is not taken for a first start', () async {
      final phone = TestPhone();
      await phone.live();
      await GameFiles(phone.folders).copy();
      for (final lose in [
        () => phone.folders.database.deleteSync(),
        () => phone.folders.database.writeAsBytesSync([]),
      ]) {
        lose();
        final result = await stuck(phone.newStarter().start());
        expect(result.problem, StartProblem.innDamaged);
        expect(result.copyMadeAt, isNotNull);
      }
    });

    test('makes way for a new one, even if there is a copy', () async {
      final phone = TestPhone(preferences: {'sync.owner': 'me'});
      await phone.live();
      await GameFiles(phone.folders).copy();
      phone.damage();
      final starter = phone.newStarter();
      await stuck(starter.start());

      final app = await running(starter, starter.startNewInn());

      await eventually(() async => await innOf(app) != null);
      expect((await innOf(app))!.name, 'Night Inn');
      expect(await phone.setting('sync.owner'), '');
      expect(phone.filesWith(TestPhone.secret), isEmpty);
    });

    test('that is replaced at night keeps its alarm', () async {
      final phone = TestPhone();
      await phone.live();
      await setAlarm(phone);
      phone.damage();
      final starter = phone.newStarter();
      await stuck(starter.start());

      final app = await running(starter, starter.startNewInn());
      final keeper = app.container.read(alarmKeeperProvider.future);

      expect(await keeper, AlarmScheduling.scheduled);
      final status = await phone.alarm.statuses().first;
      expect(status.phase, AlarmPhase.scheduled);
      expect(status.nightId, 'night-1');

      // The user can still turn it off.
      await app.container.read(alarmOnProvider.notifier).set(false);
      await eventually(
        () async =>
            (await phone.alarm.statuses().first).phase == AlarmPhase.none,
      );
    });

    test('looks for the clips again as far as it can be read', () async {
      final phone = TestPhone();
      await phone.live();
      final files = GameFiles(phone.folders);
      expect(await files.nights(), {'night-1'});
      phone.folders.database.writeAsStringSync('no database');
      expect(await files.nights(), isEmpty);
    });

    test('is found by the next start after a hint', () async {
      final phone = TestPhone();
      await phone.live();
      StartLog(phone.folder).suspect();
      final starter = phone.newStarter();
      await running(starter, starter.start());
      expect(StartLog(phone.folder).isSuspect, isFalse);
    });

    test('makes way for a new one after a hint too', () async {
      final phone = TestPhone();
      await phone.live();
      phone.damage();
      StartLog(phone.folder).suspect();
      final starter = phone.newStarter();
      await stuck(starter.start());
      await running(starter, starter.startNewInn());
      expect(StartLog(phone.folder).isSuspect, isFalse);
    });

    test('that is gone after a hint is no dead end', () async {
      final phone = TestPhone();
      StartLog(phone.folder).suspect();
      final starter = phone.newStarter();
      await running(starter, starter.start());
    });

    test('is looked for later if nobody can show it yet', () async {
      final phone = TestPhone();
      await phone.live();
      final starter = phone.newStarter();
      await running(starter, starter.start());
      expect(StartLog(phone.folder).isSuspect, isFalse);
      starter.notice(const DatabaseDamaged());
      expect(StartLog(phone.folder).isSuspect, isTrue);
    });

    test('can be replaced while the alarm does not answer', () async {
      final phone = TestPhone();
      await phone.live();
      final alarm = _SilentAlarm(now: () => phone.now);
      await alarm.schedule(planFor('night-1'));
      phone.damage();
      final starter = phone.newStarter(alarm: alarm);
      await stuck(starter.start());

      final app = await running(starter, starter.startNewInn());
      expect(await phone.setting('alarm.kept_night'), '*');

      // It answers again, and the app finds out whose alarm it keeps.
      alarm.isSilent = false;
      app.container.invalidate(alarmStatusProvider);
      await eventually(
        () async => await phone.setting('alarm.kept_night') == 'night-1',
      );
      expect(
        await app.container.read(alarmKeeperProvider.future),
        AlarmScheduling.scheduled,
      );
      final status = await alarm.statuses().first;
      expect(status.phase, AlarmPhase.scheduled);
      expect(status.nightId, 'night-1');
    });

    test('is found while the app runs', () async {
      final phone = TestPhone();
      await phone.live();
      final starter = phone.newStarter();
      final result = await starter.start() as Running;
      final shown = Completer<Stuck>();
      starter.onStuck = shown.complete;
      final reported = catchReports();
      starter.watchErrors();
      // Not every error that sounds like it means damage.
      const error = DatabaseDamaged();
      FlutterError.reportError(const FlutterErrorDetails(exception: error));
      await eventually(() async => !StartLog(phone.folder).isSuspect);
      expect(shown.isCompleted, isFalse);

      await starter.leave(result);
      phone.damage();
      FlutterError.reportError(const FlutterErrorDetails(exception: error));
      expect((await shown.future).problem, StartProblem.innDamaged);
      expect(reported, [error, error]);
    });
  });

  test('an inn from a newer version is left alone', () async {
    final phone = TestPhone();
    await phone.live();
    await phone.withDatabase(
      (db) => db.customStatement('PRAGMA user_version = 99'),
    );
    final result = await stuck(phone.newStarter().start());
    expect(result.problem, StartProblem.innTooNew);

    // Not changed, so the newer version can still open it.
    final raw = sqlite3.open(phone.folders.database.path);
    addTearDown(raw.close);
    expect(raw.userVersion, 99);
    expect(raw.select('SELECT name FROM inns').single['name'], 'Bat Towers');
  });

  test('full storage only asks for space', () async {
    final phone = TestPhone();
    final result = await stuck(
      phone
          .newStarter(
            openDatabase: (_) => throw const FileSystemException(
              '',
              '',
              OSError('No space left on device', 28),
            ),
          )
          .start(),
    );
    expect(result.problem, StartProblem.storageFull);
    expect(result.copyMadeAt, isNull);
  });

  test('blocking goes on once the app starts again', () async {
    final phone = TestPhone();
    final app = (await phone.blocker.blockableApps()).first.id;
    await phone.live();
    TestPhone.setPreferences({
      'onboarding.done': true,
      'blocking.apps': [app],
    });
    await blockSomething(phone);
    var isFull = true;
    final starter = phone.newStarter(
      openDatabase: (file) => isFull
          ? throw const FileSystemException('', '', OSError('', 28))
          : AppDatabase.open(file),
    );
    await stuck(starter.start());
    expect(await phone.blocker.activePlan(), isNull);

    isFull = false;
    final started = await running(starter, starter.start());
    await started.container.read(nightBlockingProvider.notifier).sync();
    expect(started.container.read(nightBlockingProvider), NightBlocking.on);
    expect(await phone.blocker.activePlan(), isNotNull);
  });

  group('a start that keeps breaking off', () {
    Future<StartResult> crash(TestPhone phone) async {
      final result = await phone.newStarter().start();
      // It never says that it holds.
      if (result is Running) await phone.newStarter().leave(result);
      return result;
    }

    test('leads to the recovery screen, which starts the basics', () async {
      final phone = TestPhone();
      await phone.live();
      for (var i = 0; i < StartLog.tooMany; i++) {
        expect(await crash(phone), isA<Running>());
      }
      final starter = phone.newStarter();
      expect((await stuck(starter.start())).problem, StartProblem.keepsClosing);

      final app = await running(starter, starter.start(basicsOnly: true));
      expect(app.container.read(nightBlockingProvider.exists), isTrue);
      expect(app.container.read(alarmKeeperProvider.exists), isTrue);
      expect(app.container.read(nightRecorderProvider.exists), isFalse);

      starter.holds();
      final next = phone.newStarter();
      await running(next, next.start());
    });

    test('is not the same as known trouble', () async {
      final phone = TestPhone();
      Future<Stuck> visit() => stuck(
        phone
            .newStarter(
              openDatabase: (_) =>
                  throw const FileSystemException('', '', OSError('', 28)),
            )
            .start(),
      );
      await crash(phone);
      await crash(phone);
      for (var i = 0; i < StartLog.tooMany * 2; i++) {
        expect((await visit()).problem, StartProblem.storageFull);
      }
      // What broke off before still counts.
      await crash(phone);
      expect((await visit()).problem, StartProblem.keepsClosing);
    });

    test('is forgotten once a start holds', () async {
      final phone = TestPhone();
      for (var i = 0; i < StartLog.tooMany * 2; i++) {
        final starter = phone.newStarter();
        final app = await starter.start();
        expect(app, isA<Running>());
        starter.holds();
        await starter.leave(app as Running);
      }
    });

    test('does not keep anyone out if the phone cannot write', () {
      final log = StartLog(Directory('/no/such/folder'));
      expect(log.begin(), 0);
      log
        ..holds()
        ..suspect()
        ..trust();
      expect(log.isSuspect, isFalse);
    });
  });

  test('a repaired start is reported without what it says', () async {
    final phone = TestPhone(preferences: {'telemetry.crashes': true});
    await phone.live();
    phone.damage();
    final reports = _Reports();
    final starter = phone.newStarter(
      overrides: [crashServiceProvider.overrideWithValue(reports)],
    );
    await stuck(starter.start());
    expect(reports.sent, isEmpty);

    final app = await running(starter, starter.startNewInn());
    await app.container.read(telemetryProvider).idle;
    expect(reports.sent, hasLength(1));
  });

  test('a night under way survives a killed app', () async {
    final phone = TestPhone();
    await phone.live();
    // What is on the disk in the middle of a change is all that a killed app
    // leaves behind.
    final after = TestPhone();
    await phone.withDatabase((db) async {
      await db.transaction(() async {
        await db.delete(db.coinEntries).go();
        await db
            .update(db.inns)
            .write(const InnsCompanion(name: Value('Half done')));
        for (final file in phone.folder.listSync().whereType<File>()) {
          file.copySync('${after.folder.path}/${file.uri.pathSegments.last}');
        }
      });
    });

    final starter = after.newStarter();
    final app = await running(starter, starter.start());
    expect((await innOf(app))!.name, 'Bat Towers');
    final wallet = app.container.read(walletRepositoryProvider);
    expect((await wallet.load()).coins, 90);
    expect(
      (await NightRepository(
        app.container.read(databaseProvider),
      ).loadOpen())!.id,
      'night-1',
    );
  });
}
