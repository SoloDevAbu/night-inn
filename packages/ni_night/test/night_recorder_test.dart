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
  Future<RecordingStart> start(PlanMessage plan) => _phone.start(
    RecordingPlan(
      nightId: plan.nightId,
      until: DateTime.fromMillisecondsSinceEpoch(plan.untilMs, isUtc: true),
      maxClipBytes: plan.maxClipBytes,
    ),
  );

  @override
  Future<void> stop() => _phone.stop();

  @override
  Future<String?> activeNight() => _phone.activeNight();

  @override
  Stream<RecorderState> states() => _phone.states();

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
