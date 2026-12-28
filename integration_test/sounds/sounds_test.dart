import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ni_sounds/ni_sounds.dart';

/// Plays the real loops through the real service. It cannot hear them, but it
/// proves that Android decodes both files and keeps accepting the mix.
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
}
