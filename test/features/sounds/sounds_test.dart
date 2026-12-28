import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ni_sounds/ni_sounds.dart';
import 'package:ni_sounds/ni_sounds_fake.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/time/local_time_zone.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/sounds/sounds.dart';
import 'package:night_inn/features/sounds/sounds_controller.dart';

import '../../support/app_harness.dart';

final _routes = [
  GoRoute(
    path: '/',
    builder: (_, _) => const SizedBox(),
    routes: [soundsRoute],
  ),
];

class _India extends LocalTimeZone {
  const new();

  @override
  Duration offsetAt(DateTime utc) => const Duration(hours: 5, minutes: 30);
}

void main() {
  late DateTime now;
  late ProviderContainer container;
  late FakeAmbientPlayer player;

  Future<void> open(
    WidgetTester tester, {
    Map<String, Object> preferences = const {},
    Size size = const Size(360, 780),
    double textScale = 1,
  }) async {
    now = DateTime.utc(2026, 12, 28, 17);
    container = await createTestContainer(
      now: () => now,
      preferences: preferences,
      routes: _routes,
      startup: [],
      overrides: [timeZoneProvider.overrideWithValue(const _India())],
    );
    player = container.read(ambientPlayerProvider) as FakeAmbientPlayer;
    await pumpApp(
      tester,
      container,
      location: '/sounds',
      size: size,
      textScale: textScale,
    );
    // The fire never stands still, so settling could wait forever.
    await tester.pump(const Duration(seconds: 1));
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.tap(find.text(text));
    await tester.pump();
    await tester.pump();
  }

  Finder slider(String sound) => find.byWidgetPredicate(
    (widget) =>
        widget is PixelSlider && widget.semanticLabel == '$sound volume',
  );

  Future<void> slideToEnd(
    WidgetTester tester,
    String sound, {
    required bool up,
  }) async {
    await tester.ensureVisible(slider(sound));
    await tester.drag(slider(sound), Offset(up ? 400 : -400, 0));
    await tester.pump();
    await tester.pump();
  }

  // Not from the player's stream, which cannot be awaited in fake time.
  AmbientStatus status() => container.read(ambientStatusProvider).requireValue;

  testWidgets('starts the saved mix with the timer, then stops', (
    tester,
  ) async {
    await open(tester, preferences: {'sounds.rain': 0.4});
    expect(find.text('All is quiet at the inn.'), findsOneWidget);
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/sounds_quiet.png'),
    );

    await tap(tester, 'Play');
    expect(
      status(),
      AmbientStatus(
        state: AmbientState.playing,
        volumes: const {AmbientSound.rain: 0.4, AmbientSound.fireplace: 0.5},
        stopsAt: now.add(const Duration(minutes: 45)),
      ),
    );
    expect(player.notice!.message, 'Rain and fireplace');
    expect(find.text('Fades out and stops at 11:15 PM.'), findsOneWidget);
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/sounds_playing.png'),
    );

    await tap(tester, 'Stop');
    expect(status().state, AmbientState.stopped);
    expect(find.text('Play'), findsOneWidget);
  });

  testWidgets('a slider changes what plays and is saved', (tester) async {
    await open(tester);
    await tap(tester, 'Play');
    await slideToEnd(tester, 'Rain', up: true);
    expect(status().volumes[AmbientSound.rain], 1);
    await slideToEnd(tester, 'Fireplace', up: false);
    expect(status().volumes[AmbientSound.fireplace], 0);
    expect(player.notice!.message, 'Rain');

    final settings = container.read(settingsStoreProvider);
    expect(settings.read('sounds.rain'), 1);
    expect(settings.read('sounds.fireplace'), 0);
  });

  testWidgets('a slider does not start sounds by itself', (tester) async {
    await open(tester);
    await slideToEnd(tester, 'Rain', up: true);
    expect(status().state, AmbientState.stopped);
  });

  testWidgets('silence stops the player and cannot be played', (tester) async {
    await open(tester);
    await tap(tester, 'Play');
    await slideToEnd(tester, 'Rain', up: false);
    expect(status().state, AmbientState.playing);
    await slideToEnd(tester, 'Fireplace', up: false);
    expect(status().state, AmbientState.stopped);

    expect(find.text('Turn up the rain or the fire first.'), findsOneWidget);
    await tap(tester, 'Play');
    expect(status().state, AmbientState.stopped);
  });

  testWidgets('the timer can be changed and turned off while playing', (
    tester,
  ) async {
    await open(tester);
    await tap(tester, 'Play');
    now = now.add(const Duration(minutes: 10));
    await tap(tester, '15 min');
    expect(status().stopsAt, now.add(const Duration(minutes: 15)));

    await tester.ensureVisible(find.text('Off'));
    await tap(tester, 'Off');
    expect(status().stopsAt, isNull);
    expect(
      container.read(settingsStoreProvider).read('sounds.timer_minutes'),
      0,
    );
    expect(find.text('Playing until you stop it.'), findsOneWidget);
  });

  testWidgets('shows sounds that already play, and a call', (tester) async {
    await open(tester);
    await player.play({
      AmbientSound.rain: 1,
    }, notice: AmbientNotice(title: '', message: '', actionLabel: ''));
    await tester.pump();
    await tester.pump();
    expect(find.text('Stop'), findsOneWidget);

    player.setInterrupted(interrupted: true);
    await tester.pump();
    await tester.pump();
    expect(find.text('Paused by a call or another app.'), findsOneWidget);
  });

  for (final (problem, words) in [
    (AmbientStart.audioBusy, 'Something else is using the speaker'),
    (AmbientStart.unsupported, 'This phone cannot play'),
    (AmbientStart.appHidden, 'Open Night Inn'),
  ]) {
    testWidgets('says why it cannot play: ${problem.name}', (tester) async {
      await open(tester);
      player.startProblem = problem;
      await tap(tester, 'Play');
      expect(find.textContaining(words), findsOneWidget);
      expect(find.text('Play'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });
  }

  testWidgets('fits a small phone with text at twice the size', (tester) async {
    await open(tester, size: const Size(320, 480), textScale: 2);
    await tap(tester, 'Play');
    expect(tester.takeException(), isNull);
  });
}
