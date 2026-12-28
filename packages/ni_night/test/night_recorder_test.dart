import 'package:flutter_test/flutter_test.dart';
import 'package:ni_night/ni_night.dart';
import 'package:ni_night/ni_night_fake.dart';
import 'package:ni_night/src/messages.g.dart';

/// Runs the same expectations against the fake and against the native client,
/// whose Android side is played by the fake. So the two cannot drift apart, and
/// everything that crosses to Android and back is checked.
void main() {
  group('fake', () => _contract((phone) => phone));
  group(
    'native',
    () => _contract((phone) => NativeNightRecorder(_Host(phone))),
  );
}

void _contract(NightRecorder Function(FakeNightRecorder phone) create) {
  late DateTime now;
  late FakeNightRecorder phone;
  late NightRecorder recorder;

  final bedtime = DateTime.utc(2026, 12, 28, 17);
  final morning = DateTime.utc(2026, 12, 29, 1, 30);

  RecordingPlan plan({String nightId = 'night-1', DateTime? until}) =>
      RecordingPlan(
        nightId: nightId,
        until: until ?? morning,
        maxClipBytes: 1000000,
        notice: RecordingNotice(
          title: 'Night Inn',
          message: 'Listening for sleep talk',
          actionLabel: 'Stop',
        ),
      );

  setUp(() {
    now = bedtime;
    phone = FakeNightRecorder(now: () => now)
      ..permission = MicrophonePermission.granted;
    recorder = create(phone);
  });

  test('records nothing before the user allows the microphone', () async {
    phone.permission = MicrophonePermission.denied;
    expect(await recorder.start(plan()), RecordingStart.permissionMissing);
    expect(await recorder.activeNight(), isNull);
    expect(phone.hear(SoundKind.speech), isNull);

    expect(await recorder.requestMicrophone(), MicrophonePermission.granted);
    expect(await recorder.microphonePermission(), MicrophonePermission.granted);
    expect(await recorder.start(plan()), RecordingStart.started);
    expect(await recorder.activeNight(), 'night-1');
  });

  test('asking again does not change a final no', () async {
    phone.permission = MicrophonePermission.deniedForever;
    expect(
      await recorder.requestMicrophone(),
      MicrophonePermission.deniedForever,
    );
  });

  test('records nothing if the notice would be hidden', () async {
    phone
      ..noticeAllowed = false
      ..noticeAnswer = false;
    expect(await recorder.canShowNotice(), isFalse);
    expect(await recorder.start(plan()), RecordingStart.noticeHidden);
    expect(await recorder.requestNotice(), isFalse);
    phone.noticeAnswer = true;
    expect(await recorder.requestNotice(), isTrue);
    expect(await recorder.start(plan()), RecordingStart.started);
  });

  test('can open the settings of the app', () async {
    await recorder.openAppSettings();
    expect(phone.settingsOpened, isTrue);
  });

  test('keeps every detail of a sound', () async {
    await recorder.start(plan());
    now = DateTime.utc(2026, 12, 28, 20, 0, 0, 250);
    phone.hear(
      SoundKind.speech,
      duration: const Duration(milliseconds: 3400),
      confidence: 0.75,
    );
    expect(await recorder.sounds('night-1'), [
      NightSound(
        id: 'sound-1',
        nightId: 'night-1',
        kind: SoundKind.speech,
        start: now,
        duration: const Duration(milliseconds: 3400),
        confidence: 0.75,
        clipPath: '/fake/clips/sound-1.wav',
      ),
    ]);
  });

  test('shows the state now, then every change', () async {
    await recorder.start(plan());
    final states = <RecorderState>[];
    final subscription = recorder.states().listen(states.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();

    phone.setInterrupted(interrupted: true);
    expect(phone.hear(SoundKind.snoring), isNull);
    phone.setInterrupted(interrupted: false);
    now = morning;
    phone.tick();
    await pumpEventQueue();

    expect(states, [
      RecorderState.recording,
      RecorderState.paused,
      RecorderState.recording,
      RecorderState.idle,
    ]);
    expect(await recorder.activeNight(), isNull);
  });

  test('refuses a plan that cannot work and keeps the old one', () async {
    await recorder.start(plan());
    expect(
      await recorder.start(plan(nightId: 'night-2', until: bedtime)),
      RecordingStart.alreadyOver,
    );
    phone.startProblem = RecordingStart.storageFull;
    expect(
      await recorder.start(plan(nightId: 'night-2')),
      RecordingStart.storageFull,
    );
    expect(await recorder.activeNight(), 'night-1');
  });

  test('stops when told to', () async {
    await recorder.start(plan());
    await recorder.stop();
    expect(await recorder.activeNight(), isNull);
    expect(phone.hear(SoundKind.speech), isNull);
  });

  group('the report', () {
    test('is missing for a night that was not recorded', () async {
      expect(await recorder.report('night-1'), isNull);
    });

    test('is open while recording and says how it ended', () async {
      await recorder.start(plan());
      expect(
        await recorder.report('night-1'),
        RecordingReport(nightId: 'night-1', start: bedtime),
      );
      now = morning.add(const Duration(hours: 1));
      expect(
        await recorder.report('night-1'),
        RecordingReport(
          nightId: 'night-1',
          start: bedtime,
          endedAt: morning,
          end: RecordingEnd.finished,
        ),
      );
    });

    test('tells a recording that broke off from a quiet night', () async {
      await recorder.start(plan());
      now = bedtime.add(const Duration(hours: 1));
      phone.breakOff(RecordingEnd.interrupted);
      final report = (await recorder.report('night-1'))!;
      expect(report.end, RecordingEnd.interrupted);
      expect(report.endedAt, now);
    });

    test('goes on when the same night is started again', () async {
      await recorder.start(plan());
      now = bedtime.add(const Duration(hours: 1));
      phone.breakOff(RecordingEnd.interrupted);
      now = bedtime.add(const Duration(hours: 3));
      await recorder.start(plan());
      expect(
        await recorder.report('night-1'),
        RecordingReport(
          nightId: 'night-1',
          start: bedtime,
          missed: const Duration(hours: 2),
        ),
      );
    });

    test('counts the time without a microphone', () async {
      await recorder.start(plan());
      phone.setInterrupted(interrupted: true);
      now = bedtime.add(const Duration(minutes: 10));
      phone.setInterrupted(interrupted: false);
      now = bedtime.add(const Duration(minutes: 20));
      phone.setInterrupted(interrupted: true);
      now = bedtime.add(const Duration(minutes: 25));
      await recorder.stop();
      final report = (await recorder.report('night-1'))!;
      expect(report.missed, const Duration(minutes: 15));
      expect(report.end, RecordingEnd.stopped);
    });

    test('ends when another night begins', () async {
      await recorder.start(plan());
      await recorder.start(plan(nightId: 'night-2'));
      expect((await recorder.report('night-1'))!.end, RecordingEnd.stopped);
      expect((await recorder.report('night-2'))!.end, isNull);
    });

    test('is deleted with its night', () async {
      await recorder.start(plan());
      await recorder.start(plan(nightId: 'night-2'));
      await recorder.deleteNight('night-1');
      expect(await recorder.report('night-1'), isNull);
      expect(await recorder.activeNight(), 'night-2');
      await recorder.deleteAll();
      expect(await recorder.report('night-2'), isNull);
      expect(await recorder.activeNight(), isNull);
    });
  });

  group('clips', () {
    late NightSound first;
    late NightSound second;

    setUp(() async {
      await recorder.start(plan());
      first = phone.hear(SoundKind.speech)!;
      await recorder.start(plan(nightId: 'night-2'));
      second = phone.hear(SoundKind.snoring)!;
    });

    test('play until the end', () async {
      final playback = recorder.playClip(first.id);
      await pumpEventQueue();
      phone.finishClip();
      expect(await playback, ClipPlayback.finished);
    });

    test('stop when told to, or when another one plays', () async {
      final one = recorder.playClip(first.id);
      await pumpEventQueue();
      final two = recorder.playClip(second.id);
      expect(await one, ClipPlayback.stopped);
      await recorder.stopClip();
      expect(await two, ClipPlayback.stopped);
      expect(await recorder.playClip('gone'), ClipPlayback.missing);
    });

    test('can be deleted while the sound is kept', () async {
      await recorder.deleteClip(first.id);
      await recorder.deleteClip('gone');
      final sound = (await recorder.sounds('night-1')).single;
      expect(sound.clipPath, isNull);
      expect(sound.start, first.start);
      expect(await recorder.playClip(first.id), ClipPlayback.missing);
    });

    test('go on playing when others are deleted', () async {
      final playback = recorder.playClip(first.id);
      await pumpEventQueue();
      await recorder.deleteClip(second.id);
      await recorder.deleteNight('night-2');
      phone.finishClip();
      expect(await playback, ClipPlayback.finished);
    });

    test('stop when they are deleted', () async {
      final one = recorder.playClip(first.id);
      await pumpEventQueue();
      await recorder.deleteClip(first.id);
      expect(await one, ClipPlayback.stopped);
      final two = recorder.playClip(second.id);
      await pumpEventQueue();
      await recorder.deleteNight('night-2');
      expect(await two, ClipPlayback.stopped);
    });

    test('can be deleted by night', () async {
      await recorder.deleteNight('night-1');
      expect(await recorder.sounds('night-1'), isEmpty);
      expect(await recorder.sounds('night-2'), [second]);
    });

    test('can all be deleted, also while one plays', () async {
      final playback = recorder.playClip(first.id);
      await pumpEventQueue();
      await recorder.deleteAll();
      expect(await playback, ClipPlayback.stopped);
      expect(await recorder.sounds('night-1'), isEmpty);
      expect(await recorder.sounds('night-2'), isEmpty);
    });
  });
}

class _Host extends NightHostApi {
  new(this._phone);

  final FakeNightRecorder _phone;

  @override
  Future<MicrophonePermission> microphonePermission() =>
      _phone.microphonePermission();

  @override
  Future<MicrophonePermission> requestMicrophone() =>
      _phone.requestMicrophone();

  @override
  Future<bool> canShowNotice() => _phone.canShowNotice();

  @override
  Future<bool> requestNotice() => _phone.requestNotice();

  @override
  Future<void> openAppSettings() => _phone.openAppSettings();

  @override
  Future<RecordingStart> start(PlanMessage plan) => _phone.start(
    RecordingPlan(
      nightId: plan.nightId,
      until: DateTime.fromMillisecondsSinceEpoch(plan.untilMs, isUtc: true),
      maxClipBytes: plan.maxClipBytes,
      notice: plan.notice,
    ),
  );

  @override
  Future<void> stop() => _phone.stop();

  @override
  Future<String?> activeNight() => _phone.activeNight();

  @override
  Stream<RecorderState> states() => _phone.states();

  @override
  Future<ReportMessage?> report(String nightId) async {
    final report = await _phone.report(nightId);
    if (report == null) return null;
    return ReportMessage(
      nightId: report.nightId,
      startMs: report.start.millisecondsSinceEpoch,
      missedMs: report.missed.inMilliseconds,
      endMs: report.endedAt?.millisecondsSinceEpoch,
      end: report.end,
    );
  }

  @override
  Future<List<SoundMessage>> sounds(String nightId) async => [
    for (final sound in await _phone.sounds(nightId))
      SoundMessage(
        id: sound.id,
        nightId: sound.nightId,
        kind: sound.kind,
        startMs: sound.start.millisecondsSinceEpoch,
        durationMs: sound.duration.inMilliseconds,
        confidence: sound.confidence,
        clipPath: sound.clipPath,
      ),
  ];

  @override
  Future<ClipPlayback> playClip(String soundId) => _phone.playClip(soundId);

  @override
  Future<void> stopClip() => _phone.stopClip();

  @override
  Future<void> deleteClip(String soundId) => _phone.deleteClip(soundId);

  @override
  Future<void> deleteNight(String nightId) => _phone.deleteNight(nightId);

  @override
  Future<void> deleteAll() => _phone.deleteAll();
}
