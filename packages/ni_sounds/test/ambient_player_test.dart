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

  final notice = AmbientNotice(
    title: 'Night Inn',
    message: 'Rain and fireplace',
    actionLabel: 'Stop',
  );

  Future<AmbientState> state() async => (await player.statuses().first).state;

  setUp(() {
    now = DateTime.utc(2026, 12, 28, 17);
    phone = FakeAmbientPlayer(now: () => now);
    player = create(phone);
  });

  test('shows the status now, then every change', () async {
    final statuses = <AmbientStatus>[];
    final subscription = player.statuses().listen(statuses.add);
    addTearDown(subscription.cancel);
    await pumpEventQueue();

    expect(await player.play(mix, notice: notice), AmbientStart.playing);
    expect(phone.notice, notice);
    phone
      ..setInterrupted(interrupted: true)
      ..setInterrupted(interrupted: false);
    await player.stop();
    await pumpEventQueue();

    expect(statuses, const [
      AmbientStatus(state: AmbientState.stopped),
      AmbientStatus(state: AmbientState.playing, volumes: mix),
      AmbientStatus(state: AmbientState.paused, volumes: mix),
      AmbientStatus(state: AmbientState.playing, volumes: mix),
      AmbientStatus(state: AmbientState.stopped),
    ]);
  });

  test('stops when the timer ends, also after the mix changed', () async {
    await player.play(mix, notice: notice);
    await player.setSleepTimer(const Duration(minutes: 30));
    now = now.add(const Duration(minutes: 29));
    await player.play({AmbientSound.rain: 1}, notice: notice);
    expect(await state(), AmbientState.playing);
    now = now.add(const Duration(minutes: 1));
    expect(await state(), AmbientState.stopped);
  });

  test('the mix and the timer can be read back', () async {
    await player.play(mix, notice: notice);
    await player.setSleepTimer(const Duration(minutes: 30));
    expect(
      await player.statuses().first,
      AmbientStatus(
        state: AmbientState.playing,
        volumes: mix,
        stopsAt: now.add(const Duration(minutes: 30)),
      ),
    );
  });

  test('the timer can be turned off', () async {
    await player.play(mix, notice: notice);
    await player.setSleepTimer(const Duration(minutes: 30));
    await player.setSleepTimer(null);
    now = now.add(const Duration(hours: 8));
    expect(await state(), AmbientState.playing);
  });

  test('the timer ends with the sound', () async {
    await player.setSleepTimer(const Duration(minutes: 1));
    await player.play(mix, notice: notice);
    await player.setSleepTimer(const Duration(minutes: 1));
    await player.stop();
    await player.play(mix, notice: notice);
    now = now.add(const Duration(minutes: 5));
    expect(await state(), AmbientState.playing);
  });

  test('says when it cannot play', () async {
    phone.startProblem = AmbientStart.audioBusy;
    expect(await player.play(mix, notice: notice), AmbientStart.audioBusy);
    expect(await state(), AmbientState.stopped);
  });

  test('refuses volumes that make no sense', () async {
    for (final volumes in <Map<AmbientSound, double>>[
      {},
      {AmbientSound.rain: -0.1},
      {AmbientSound.rain: 1.1},
      {AmbientSound.rain: double.nan},
    ]) {
      await expectLater(
        player.play(volumes, notice: notice),
        throwsArgumentError,
      );
    }
  });
}

class _Host extends SoundsHostApi {
  new(this._phone);

  final FakeAmbientPlayer _phone;

  @override
  Future<AmbientStart> play(
    Map<AmbientSound, double> volumes,
    AmbientNotice notice,
  ) => _phone.play(volumes, notice: notice);

  @override
  Future<void> setSleepTimer(int? stopAfterMs) => _phone.setSleepTimer(
    stopAfterMs == null ? null : Duration(milliseconds: stopAfterMs),
  );

  @override
  Future<void> stop() => _phone.stop();

  @override
  Stream<StatusMessage> statuses() => _phone.statuses().map(
    (status) => StatusMessage(
      state: status.state,
      volumes: status.volumes,
      stopsAtMs: status.stopsAt?.millisecondsSinceEpoch,
    ),
  );
}
