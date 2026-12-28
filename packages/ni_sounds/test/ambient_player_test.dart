import 'package:flutter_test/flutter_test.dart';
import 'package:ni_sounds/ni_sounds.dart';
import 'package:ni_sounds/ni_sounds_fake.dart';
import 'package:ni_sounds/src/messages.g.dart';

/// Runs the same expectations against the fake and against the native client,
/// whose Android side is played by the fake. So the two cannot drift apart, and
/// everything that crosses to Android and back is checked.
void main() {
  group('fake', () => _contract((phone) => phone));
  group(
    'native',
    () => _contract((phone) => NativeAmbientPlayer(_Host(phone))),
  );
}

void _contract(AmbientPlayer Function(FakeAmbientPlayer phone) create) {
  late DateTime now;
  late FakeAmbientPlayer phone;
  late AmbientPlayer player;

  const mix = {AmbientSound.rain: 0.8, AmbientSound.fireplace: 0.25};

  setUp(() {
    now = DateTime.utc(2026, 12, 28, 17);
    phone = FakeAmbientPlayer(now: () => now);
    player = create(phone);
  });

  test('shows the state now, then every change', () async {
    final states = <AmbientState>[];
    final subscription = player.states().listen(states.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();

    expect(await player.play(mix), AmbientStart.playing);
    expect(phone.volumes, mix);
    phone
      ..setInterrupted(interrupted: true)
      ..setInterrupted(interrupted: false);
    await player.stop();
    await pumpEventQueue();

    expect(states, [
      AmbientState.stopped,
      AmbientState.playing,
      AmbientState.paused,
      AmbientState.playing,
      AmbientState.stopped,
    ]);
    expect(phone.volumes, isEmpty);
  });

  test('stops when the timer ends, also after the mix changed', () async {
    await player.play(mix);
    await player.setSleepTimer(const Duration(minutes: 30));
    now = now.add(const Duration(minutes: 29));
    await player.play({AmbientSound.rain: 1});
    expect(await player.states().first, AmbientState.playing);
    now = now.add(const Duration(minutes: 1));
    expect(await player.states().first, AmbientState.stopped);
  });

  test('the timer can be turned off', () async {
    await player.play(mix);
    await player.setSleepTimer(const Duration(minutes: 30));
    await player.setSleepTimer(null);
    now = now.add(const Duration(hours: 8));
    expect(await player.states().first, AmbientState.playing);
  });

  test('the timer ends with the sound', () async {
    await player.setSleepTimer(const Duration(minutes: 1));
    await player.play(mix);
    await player.setSleepTimer(const Duration(minutes: 1));
    await player.stop();
    await player.play(mix);
    now = now.add(const Duration(minutes: 5));
    expect(await player.states().first, AmbientState.playing);
  });

  test('says when it cannot play', () async {
    phone.startProblem = AmbientStart.audioBusy;
    expect(await player.play(mix), AmbientStart.audioBusy);
    expect(await player.states().first, AmbientState.stopped);
  });

  test('refuses volumes that make no sense', () async {
    for (final volumes in <Map<AmbientSound, double>>[
      {},
      {AmbientSound.rain: -0.1},
      {AmbientSound.rain: 1.1},
      {AmbientSound.rain: double.nan},
    ]) {
      await expectLater(player.play(volumes), throwsArgumentError);
    }
  });
}

class _Host extends SoundsHostApi {
  new(this._phone);

  final FakeAmbientPlayer _phone;

  @override
  Future<AmbientStart> play(Map<AmbientSound, double> volumes) =>
      _phone.play(volumes);

  @override
  Future<void> setSleepTimer(int? stopAfterMs) => _phone.setSleepTimer(
    stopAfterMs == null ? null : Duration(milliseconds: stopAfterMs),
  );

  @override
  Future<void> stop() => _phone.stop();

  @override
  Stream<AmbientState> states() => _phone.states();
}
