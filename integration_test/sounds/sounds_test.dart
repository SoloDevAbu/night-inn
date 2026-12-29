import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ni_sounds/ni_sounds.dart';
import 'package:night_inn/game/effects/game_cue.dart';

/// Plays the real loops through the real service. It cannot hear them, but it
/// proves that Android decodes all files and keeps accepting the mix.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final player = NativeAmbientPlayer();
  final notice = AmbientNotice(
    title: 'Sleep sounds',
    message: 'Rain and fireplace',
    actionLabel: 'Stop',
  );
  const mix = {AmbientSound.rain: 0.5, AmbientSound.fireplace: 0.5};

  Future<void> waitFor(AmbientState state) => player
      .statuses()
      .firstWhere((status) => status.state == state)
      .timeout(const Duration(seconds: 20));

  tearDown(player.stop);

  testWidgets('plays until the timer ends', (tester) async {
    await tester.pumpWidget(const SizedBox());
    expect(await player.play(mix, notice: notice), AmbientStart.playing);
    await Future<void>.delayed(const Duration(seconds: 3));
    final status = await player.statuses().first;
    expect(status.state, AmbientState.playing);
    expect(status.volumes, mix);

    await player.setSleepTimer(const Duration(seconds: 3));
    await waitFor(AmbientState.stopped);
  });

  testWidgets('can start again right after stopping', (tester) async {
    await tester.pumpWidget(const SizedBox());
    for (var i = 0; i < 3; i++) {
      expect(await player.play(mix, notice: notice), AmbientStart.playing);
      await player.stop();
      expect((await player.statuses().first).state, AmbientState.stopped);
    }
    expect(await player.play(mix, notice: notice), AmbientStart.playing);
    // Long enough for the services of the earlier rounds to end.
    await Future<void>.delayed(const Duration(seconds: 3));
    expect((await player.statuses().first).state, AmbientState.playing);
  });

  testWidgets('plays every effect of the game, until it is let go', (
    tester,
  ) async {
    await tester.pumpWidget(const SizedBox());
    final effects = NativeEffectPlayer();
    addTearDown(effects.release);
    Future<bool> canPlay(GameCue cue) async {
      for (var i = 0; i < 50; i++) {
        if (await effects.play(cue.asset)) return true;
        await Future<void>.delayed(const Duration(milliseconds: 100));
      }
      return false;
    }

    // Twice, because the inn goes quiet every night.
    for (var i = 0; i < 2; i++) {
      await effects.prepare([for (final cue in GameCue.values) cue.asset]);
      for (final cue in GameCue.values) {
        expect(await canPlay(cue), isTrue, reason: cue.name);
      }
      await effects.release();
      expect(await effects.play(GameCue.tap.asset), isFalse);
    }
    // A missing file must not stop the game.
    await effects.prepare(['assets/audio/effects/none.wav']);
    expect(await effects.play('assets/audio/effects/none.wav'), isFalse);
  });
}
