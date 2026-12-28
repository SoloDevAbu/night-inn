import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ni_night/ni_night.dart' as native;
import 'package:ni_night/ni_night_fake.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/recording/recording_repository.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/local_time_zone.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/recording/night_recording.dart';

import '../../support/app_harness.dart';

final bedtime = DateTime.utc(2026, 12, 28, 17, 30);
final wakeTime = DateTime.utc(2026, 12, 29, 1, 30);

final class _India extends LocalTimeZone {
  const new();

  @override
  Duration offsetAt(DateTime utc) => const Duration(hours: 5, minutes: 30);
}

/// The app with a phone whose clips are real files.
final class Phone {
  new _(this.container, this._folder, this._now);

  static Future<Phone> create({
    bool isOn = false,
    List<RouteBase>? routes,
  }) async {
    final folder = Directory.systemTemp.createTempSync('recording');
    addTearDown(() => folder.deleteSync(recursive: true));
    final now = _Now(bedtime);
    final container = await createTestContainer(
      now: () => now.value,
      preferences: {if (isOn) 'recording.enabled': true},
      routes: routes,
      startup: [nightRecordingProvider],
      overrides: [
        recordingRepositoryProvider.overrideWith(
          (ref) => RecordingRepository(
            ref.watch(databaseProvider),
            Directory('${folder.path}/recordings'),
          ),
        ),
        timeZoneProvider.overrideWithValue(const _India()),
      ],
    );
    final phone = Phone._(container, folder, now);
    phone.recorder.clipFolder = phone.clipFolder.path;
    if (isOn) phone.recorder.permission = native.MicrophonePermission.granted;
    return phone;
  }

  final ProviderContainer container;
  final Directory _folder;
  final _Now _now;

  FakeNightRecorder get recorder =>
      container.read(nightRecorderProvider) as FakeNightRecorder;
  NightRecording get recording =>
      container.read(nightRecordingProvider.notifier);
  RecordingStatus get status => container.read(nightRecordingProvider);
  Directory get clipFolder => Directory('${_folder.path}/recordings');

  DateTime get now => _now.value;
  set now(DateTime value) => _now.value = value;

  Future<void> openInn([String id = 'night']) => container
      .read(nightRepositoryProvider)
      .open(
        Night.open(
          id: id,
          plan: PlannedNight(
            date: LocalDate(2026, 12, 28),
            bedtime: bedtime,
            wakeTime: wakeTime,
            bedtimeOffset: const Duration(hours: 5, minutes: 30),
            wakeOffset: const Duration(hours: 5, minutes: 30),
          ),
          at: now,
        ),
      );

  Future<void> closeInn([String id = 'night']) => container
      .read(nightRepositoryProvider)
      .change(id, (night) => night.close(now));

  /// The sleeper makes a sound, of which [clip] is kept.
  native.NightSound? hear(
    native.SoundKind kind, {
    Duration duration = const Duration(seconds: 4),
    Duration clip = const Duration(seconds: 4),
  }) {
    final sound = recorder.hear(kind, duration: duration);
    if (sound != null) {
      File(sound.clipPath!)
        ..createSync(recursive: true)
        ..writeAsBytesSync(List.filled(44 + clip.inMilliseconds * 32, 0));
    }
    return sound;
  }
}

class _Now {
  new(this.value);

  DateTime value;
}
