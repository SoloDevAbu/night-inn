import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ni_alarm/ni_alarm.dart';
import 'package:ni_alarm/ni_alarm_fake.dart';
import 'package:ni_blocking/ni_blocking.dart';
import 'package:ni_blocking/ni_blocking_fake.dart';
import 'package:ni_health/ni_health_fake.dart';
import 'package:ni_media/ni_media_fake.dart';
import 'package:ni_night/ni_night.dart' as native;
import 'package:ni_night/ni_night.dart' hide SoundKind;
import 'package:ni_night/ni_night_fake.dart';
import 'package:ni_sounds/ni_sounds_fake.dart';
import 'package:ni_speech/ni_speech_fake.dart';
import 'package:ni_widget/ni_widget_fake.dart';
import 'package:night_inn/app/recovery/app_starter.dart';
import 'package:night_inn/data/app_folders.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/economy/wallet_repository.dart';
import 'package:night_inn/data/inn/inn_repository.dart';
import 'package:night_inn/data/night/night_repository.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/recording/recording_repository.dart';
import 'package:night_inn/data/settings/settings_store.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/recording/sound_clip.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

final evening = DateTime.utc(2026, 12, 28, 20);
final wakeTime = DateTime.utc(2026, 12, 29, 6);

Night nightNow({String id = 'night-1'}) => Night.open(
  id: id,
  plan: PlannedNight(
    date: LocalDate(2026, 12, 28),
    bedtime: evening,
    wakeTime: wakeTime,
    bedtimeOffset: Duration.zero,
    wakeOffset: Duration.zero,
  ),
  at: evening,
);

/// A phone with real files, fake plugins and settings in memory. Each
/// [newStarter] is the app opened anew.
final class TestPhone {
  new({Map<String, Object> preferences = const {}}) {
    addTearDown(() {
      if (folder.existsSync()) folder.deleteSync(recursive: true);
    });
    setPreferences({'onboarding.done': true, ...preferences});
    PackageInfo.setMockInitialValues(
      appName: 'Night Inn',
      packageName: 'com.solodevabu.nightinn',
      version: '0.1.0',
      buildNumber: '1',
      buildSignature: '',
    );
  }

  static void setPreferences(Map<String, Object> preferences) =>
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.withData(preferences);

  final Directory folder = Directory.systemTemp.createTempSync('night_inn');
  late final folders = AppFolders(folder);
  DateTime now = evening.add(const Duration(hours: 1));

  late final blocker = FakeAppBlocker(now: () => now);
  late final alarm = FakeGentleAlarm(now: () => now);
  late final recorder = FakeNightRecorder(now: () => now);

  late final List<Override> plugins = [
    clockProvider.overrideWithValue(() => now),
    ambientPlayerProvider.overrideWithValue(FakeAmbientPlayer(now: () => now)),
    effectPlayerProvider.overrideWithValue(FakeEffectPlayer()),
    innWidgetProvider.overrideWithValue(FakeInnWidget(now: () => now)),
    nightRecorderProvider.overrideWithValue(recorder),
    revealExporterProvider.overrideWithValue(FakeRevealExporter()),
    sleepHealthProvider.overrideWithValue(FakeSleepHealth()),
    speechToTextProvider.overrideWithValue(FakeSpeechToText()),
  ];

  AppStarter newStarter({
    Future<SettingsStore> Function()? openSettings,
    AppDatabase Function(File file)? openDatabase,
    List<Override> overrides = const [],
    AppBlocker? blocker,
    GentleAlarm? alarm,
  }) => AppStarter(
    findFolders: () async => folders,
    openSettings: openSettings ?? SettingsStore.open,
    openDatabase: openDatabase ?? AppDatabase.open,
    overrides: [
      ...plugins,
      appBlockerProvider.overrideWithValue(blocker ?? this.blocker),
      gentleAlarmProvider.overrideWithValue(alarm ?? this.alarm),
      ...overrides,
    ],
  );

  Future<Object?> setting(String key) async =>
      (await SettingsStore.open()).read(key);

  /// Works on the database while the app is closed.
  Future<T> withDatabase<T>(Future<T> Function(AppDatabase db) work) async {
    final db = AppDatabase.open(folders.database);
    try {
      return await work(db);
    } finally {
      await db.close();
    }
  }

  /// An inn with a name, coins, an open night and a clip with a transcript.
  Future<void> live({String name = 'Bat Towers'}) => withDatabase((db) async {
    folders.recordings.createSync();
    File('${folders.recordings.path}/clip.wav').writeAsBytesSync([1, 2, 3]);
    await InnRepository(db).create(Inn.fresh(id: 'inn', name: name, seed: 7));
    await WalletRepository(db).pay(
      CoinEntry(id: 'gift', amount: 90, reason: CoinReason.quest, at: evening),
    );
    await NightRepository(db).open(nightNow());
    await RecordingRepository(db, folders.recordings).add(
      SoundClip(
        id: 'clip',
        nightId: 'night-1',
        kind: SoundKind.sleepTalk,
        startedAt: evening,
        length: const Duration(seconds: 3),
        fileName: 'clip.wav',
        transcript: secret,
      ),
    );
  });

  /// The recorder catches a sound in the open night, which the app has not
  /// brought into the database yet.
  Future<void> hearSomething() async {
    recorder
      ..permission = MicrophonePermission.granted
      ..clipFolder = folders.recordings.path;
    await recorder.start(
      RecordingPlan(
        nightId: 'night-1',
        until: wakeTime,
        maxClipBytes: 1000,
        notice: RecordingNotice(title: '', message: '', actionLabel: ''),
      ),
    );
    final sound = recorder.hear(native.SoundKind.speech)!;
    File(sound.clipPath!).writeAsBytesSync(List.filled(32044, 0));
    await recorder.stop();
  }

  static const secret = 'the purple giraffe owes me money';

  /// Overwrites everything after the first page of the database.
  void damage() {
    final file = folders.database;
    final size = file.lengthSync();
    final data = file.openSync(mode: FileMode.append);
    try {
      data
        ..setPositionSync(100)
        ..writeFromSync(List.filled(size - 100, 0x5a));
    } finally {
      data.closeSync();
    }
  }

  /// Every file that holds [text].
  List<String> filesWith(String text) => [
    for (final file in folder.listSync(recursive: true).whereType<File>())
      if (String.fromCharCodes(file.readAsBytesSync()).contains(text))
        file.path.split('/').last,
  ];
}

/// Collects errors that would only be printed.
List<Object> catchReports() {
  final reported = <Object>[];
  final before = FlutterError.onError;
  FlutterError.onError = (details) => reported.add(details.exception);
  addTearDown(() => FlutterError.onError = before);
  return reported;
}
