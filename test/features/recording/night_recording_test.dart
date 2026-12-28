import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ni_night/ni_night.dart' as native;
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/domain/recording/sound_clip.dart';
import 'package:night_inn/features/recording/recording.dart';

import 'support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  /// Waits for the database, files and plugin.
  Future<void> settle(Phone phone) async {
    await pumpEventQueue(times: 50);
    await phone.recording.idle;
    await pumpEventQueue(times: 50);
    await phone.recording.idle;
  }

  Future<List<SoundClip>> clips(Phone phone) =>
      phone.container.read(recordingRepositoryProvider).loadAll();

  void resume() {
    [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(
      TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged,
    );
  }

  test('never records before the user turns it on', () async {
    final phone = await Phone.create();
    phone.recorder.permission = native.MicrophonePermission.granted;
    await phone.openInn();
    await settle(phone);
    expect(phone.status, RecordingStatus.off);
    expect(await phone.recorder.activeNight(), isNull);
    expect(await phone.recorder.report('night'), isNull);
  });

  test('stays off if the microphone is refused', () async {
    final phone = await Phone.create();
    phone.recorder.answer = native.MicrophonePermission.denied;
    await phone.openInn();
    expect(await phone.recording.turnOn(), native.MicrophonePermission.denied);
    await settle(phone);
    expect(phone.container.read(recordingEnabledProvider), isFalse);
    expect(await phone.recorder.activeNight(), isNull);
  });

  test('records while the inn is open, until the wake time', () async {
    final phone = await Phone.create(isOn: true);
    await settle(phone);
    expect(phone.status, RecordingStatus.ready);

    await phone.openInn();
    await settle(phone);
    expect(phone.status, RecordingStatus.recording);

    phone.now = wakeTime;
    phone.recorder.tick();
    await settle(phone);
    expect(phone.status, RecordingStatus.ready);
    final report = await phone.recorder.report('night');
    expect(report?.end, native.RecordingEnd.finished);
  });

  test('stops when the inn closes and goes on when it opens again', () async {
    final phone = await Phone.create(isOn: true);
    await phone.openInn();
    await settle(phone);
    phone.now = bedtime.add(const Duration(hours: 1));
    await phone.closeInn();
    await settle(phone);
    expect(await phone.recorder.activeNight(), isNull);

    phone.now = bedtime.add(const Duration(hours: 2));
    await phone.openInn('ignored');
    await settle(phone);
    expect(await phone.recorder.activeNight(), 'night');
  });

  test('turning it off stops at once', () async {
    final phone = await Phone.create(isOn: true);
    await phone.openInn();
    await settle(phone);
    await phone.recording.turnOff();
    await settle(phone);
    expect(phone.status, RecordingStatus.off);
    expect(await phone.recorder.activeNight(), isNull);
  });

  test('respects the button on the notice for the rest of the night', () async {
    final phone = await Phone.create(isOn: true);
    await phone.openInn();
    await settle(phone);
    phone.now = bedtime.add(const Duration(hours: 1));
    await phone.recorder.stop();
    await settle(phone);
    expect(phone.status, RecordingStatus.stopped);

    resume();
    await settle(phone);
    expect(phone.status, RecordingStatus.stopped);

    await phone.recording.startAgain();
    expect(phone.status, RecordingStatus.recording);
  });

  test('deleting everything does not undo the stop', () async {
    final phone = await Phone.create(isOn: true);
    await phone.openInn();
    await settle(phone);
    phone
      ..hear(native.SoundKind.speech)
      ..now = bedtime.add(const Duration(hours: 1));
    await phone.recorder.stop();
    expect(await phone.recording.deleteAll(), isTrue);
    await settle(phone);
    expect(phone.status, RecordingStatus.stopped);
    expect(await phone.recorder.activeNight(), isNull);
    resume();
    await settle(phone);
    expect(phone.status, RecordingStatus.stopped);

    // Going to bed a second time is a new decision.
    await phone.closeInn();
    phone.now = bedtime.add(const Duration(hours: 2));
    await phone.openInn();
    await settle(phone);
    expect(phone.status, RecordingStatus.recording);
  });

  test('stops when notices are switched off during the night', () async {
    final phone = await Phone.create(isOn: true);
    await phone.openInn();
    await settle(phone);
    phone.recorder.noticeAllowed = false;
    resume();
    await settle(phone);
    expect(phone.status, RecordingStatus.needsNotice);
    expect(await phone.recorder.activeNight(), isNull);

    // The user did not stop it, so it goes on once the notice shows again.
    phone.recorder.noticeAllowed = true;
    resume();
    await settle(phone);
    expect(phone.status, RecordingStatus.recording);

    // From here on, a stop is the user's own again.
    await phone.recorder.stop();
    await settle(phone);
    expect(phone.status, RecordingStatus.stopped);
  });

  test('goes on after it broke off, once the app is in front', () async {
    final phone = await Phone.create(isOn: true);
    await phone.openInn();
    await settle(phone);
    phone.recorder
      ..startProblem = native.RecordingStart.notInFront
      ..breakOff(native.RecordingEnd.interrupted);
    await settle(phone);
    expect(await phone.recorder.activeNight(), isNull);

    phone.recorder.startProblem = null;
    resume();
    await settle(phone);
    expect(await phone.recorder.activeNight(), 'night');
  });

  test('says why it cannot record', () async {
    final phone = await Phone.create(isOn: true);
    await phone.openInn();
    for (final (problem, status) in [
      (native.RecordingStart.microphoneBusy, RecordingStatus.microphoneBusy),
      (native.RecordingStart.storageFull, RecordingStatus.storageFull),
      (native.RecordingStart.unsupported, RecordingStatus.unsupported),
      (
        native.RecordingStart.permissionMissing,
        RecordingStatus.needsMicrophone,
      ),
      (native.RecordingStart.noticeHidden, RecordingStatus.needsNotice),
    ]) {
      await settle(phone);
      phone.recorder.startProblem = problem;
      await phone.recorder.stop();
      await settle(phone);
      await phone.recording.startAgain();
      expect(phone.status, status);
    }
  });

  test('shows when another app has the microphone', () async {
    final phone = await Phone.create(isOn: true);
    await phone.openInn();
    await settle(phone);
    phone.recorder.setInterrupted(interrupted: true);
    await settle(phone);
    expect(phone.status, RecordingStatus.paused);
    phone.recorder.setInterrupted(interrupted: false);
    await settle(phone);
    expect(phone.status, RecordingStatus.recording);
  });

  test('brings clips into the database once', () async {
    final phone = await Phone.create(isOn: true);
    await phone.openInn();
    await settle(phone);
    phone
      ..now = bedtime.add(const Duration(hours: 3))
      ..hear(native.SoundKind.speech)
      ..hear(
        native.SoundKind.snoring,
        duration: const Duration(minutes: 9),
        clip: const Duration(seconds: 12),
      );
    resume();
    await settle(phone);
    phone.hear(native.SoundKind.speech);
    await phone.closeInn();
    await settle(phone);
    resume();
    await settle(phone);

    final saved = await clips(phone);
    expect(saved.map((clip) => (clip.id, clip.kind, clip.length)), [
      ('sound-1', SoundKind.sleepTalk, const Duration(seconds: 4)),
      ('sound-2', SoundKind.snoring, const Duration(seconds: 12)),
      ('sound-3', SoundKind.sleepTalk, const Duration(seconds: 4)),
    ]);
    expect(saved.first.fileName, 'sound-1.wav');
    expect(saved.first.startedAt, phone.now);
    expect(
      phone.container
          .read(settingsStoreProvider)
          .read('recording.pending_nights'),
      isEmpty,
    );
  });

  test('forgets clips that made room for newer ones', () async {
    final phone = await Phone.create(isOn: true);
    await phone.openInn();
    await settle(phone);
    final sound = phone.hear(native.SoundKind.speech)!;
    resume();
    await settle(phone);
    expect(await clips(phone), hasLength(1));
    File(sound.clipPath!).deleteSync();
    resume();
    await settle(phone);
    expect(await clips(phone), isEmpty);
  });

  test('deletes one clip and keeps the others', () async {
    final phone = await Phone.create(isOn: true);
    await phone.openInn();
    await settle(phone);
    phone
      ..hear(native.SoundKind.speech)
      ..hear(native.SoundKind.snoring);
    resume();
    await settle(phone);

    expect(await phone.recording.delete((await clips(phone)).first), isTrue);
    resume();
    await settle(phone);
    expect((await clips(phone)).single.id, 'sound-2');
    expect(phone.clipFolder.listSync(), hasLength(1));
  });

  test('deletes everything, also what is not in the database yet', () async {
    final phone = await Phone.create(isOn: true);
    await phone.openInn();
    await settle(phone);
    phone.hear(native.SoundKind.speech);
    resume();
    await settle(phone);
    phone
      ..hear(native.SoundKind.speech)
      ..now = bedtime.add(const Duration(hours: 1));

    expect(await phone.recording.deleteAll(), isTrue);
    await settle(phone);
    expect(await clips(phone), isEmpty);
    expect(phone.clipFolder.listSync(), isEmpty);
    expect(await phone.recorder.sounds('night'), isEmpty);
    // The night goes on with a clean slate.
    expect(phone.status, RecordingStatus.recording);
    expect((await phone.recorder.report('night'))?.start, phone.now);
  });

  test('sums up a night in numbers', () async {
    final phone = await Phone.create(isOn: true);
    final sounds = phone.container.listen(
      nightSoundsProvider('night').future,
      (_, _) {},
    );
    expect(await sounds.read(), isNull);
    await phone.openInn();
    await settle(phone);
    phone
      ..hear(native.SoundKind.snoring, duration: const Duration(minutes: 9))
      ..hear(native.SoundKind.snoring, duration: const Duration(minutes: 3))
      ..hear(native.SoundKind.speech);
    phone.recorder
      ..startProblem = native.RecordingStart.storageFull
      ..breakOff(native.RecordingEnd.storageFull);
    await settle(phone);
    expect(
      await sounds.read(),
      const NightSounds(
        snoring: Duration(minutes: 12),
        talks: 1,
        brokeOff: true,
      ),
    );
  });

  test('tells a night that was stopped early from a quiet one', () async {
    final morning = wakeTime.subtract(const Duration(minutes: 1));
    for (final (stoppedAt, brokeOff) in [
      (bedtime.add(const Duration(hours: 1)), true),
      (morning, false),
    ]) {
      final phone = await Phone.create(isOn: true);
      final sounds = phone.container.listen(
        nightSoundsProvider('night').future,
        (_, _) {},
      );
      await phone.openInn();
      await settle(phone);
      phone.now = stoppedAt;
      await phone.recorder.stop();
      phone.now = morning;
      await phone.closeInn();
      await settle(phone);
      expect((await sounds.read())?.brokeOff, brokeOff);
    }
  });
}
