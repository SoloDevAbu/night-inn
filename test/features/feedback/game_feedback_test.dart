import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ni_alarm/ni_alarm.dart';
import 'package:ni_alarm/ni_alarm_fake.dart';
import 'package:ni_night/ni_night.dart' show MicrophonePermission;
import 'package:ni_night/ni_night_fake.dart';
import 'package:ni_sounds/ni_sounds.dart';
import 'package:ni_sounds/ni_sounds_fake.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/features/alarm/alarm.dart';
import 'package:night_inn/features/feedback/feedback.dart';
import 'package:night_inn/features/guests/guests.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/recording/recording.dart';
import 'package:night_inn/features/settings/settings.dart';
import 'package:night_inn/features/sleep/sleep.dart';

import '../../domain/support.dart';
import '../../support/app_harness.dart';
import '../arrivals/support.dart';
import '../guests/support.dart';

const _tick = 'HapticFeedbackType.selectionClick';
const _thud = 'HapticFeedbackType.mediumImpact';

void main() {
  late DateTime now;
  late ProviderContainer container;
  late List<Object?> ticks;

  FakeEffectPlayer player() =>
      container.read(effectPlayerProvider) as FakeEffectPlayer;
  List<String> heard() => [
    for (final asset in player().played)
      GameCue.values.firstWhere((cue) => cue.asset == asset).name,
  ];

  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    now = plannedNight().bedtime;
    ticks = [];
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          ..setMockMethodCallHandler(SystemChannels.platform, (call) async {
            if (call.method == 'HapticFeedback.vibrate') {
              ticks.add(call.arguments);
            }
            return null;
          });
    addTearDown(
      () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
    );
  });

  /// Starts the app without its screens.
  Future<GameFeedback> start({
    Map<String, Object> preferences = const {},
    RecordingStatus? recording,
    Night? night,
  }) async {
    container = await createTestContainer(
      now: () => now,
      preferences: preferences,
      startup: [],
      overrides: [
        if (recording != null)
          nightRecordingProvider.overrideWithBuild((_, _) => recording),
      ],
    );
    if (night != null) {
      await container.read(nightRepositoryProvider).open(night);
    }
    final feedback = container.listen(feedbackProvider, (_, _) {});
    await pumpEventQueue();
    return feedback.read();
  }

  Future<void> pay(String id, int amount, CoinReason reason) async {
    await container
        .read(walletRepositoryProvider)
        .pay(CoinEntry(id: id, amount: amount, reason: reason, at: now));
    await pumpEventQueue();
  }

  /// The user goes to another app.
  void leaveApp() {
    void go(List<AppLifecycleState> states) => states.forEach(
      TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged,
    );
    go([
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]);
    addTearDown(
      () => go([
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ]),
    );
  }

  Night openNight() {
    final plan = plannedNight();
    return Night.open(id: 'night', plan: plan, at: plan.bedtime);
  }

  test('answers every touch with its own sound and a tick', () async {
    final feedback = await start();
    PixelTouch.values.forEach(feedback.touch);
    await pumpEventQueue();

    // Nothing rattles while a slider moves.
    expect(heard(), ['tap', 'switchOn', 'switchOff']);
    expect(ticks, [_tick, _tick, _tick, _tick]);
  });

  test('larger things are felt more strongly', () async {
    (await start()).play(GameCue.repair);
    await pumpEventQueue();
    expect(heard(), ['repair']);
    expect(ticks, [_thud]);
  });

  test('without sounds nothing is even loaded', () async {
    final feedback = await start(preferences: {'feedback.sounds': false});
    expect(player().prepared, isEmpty);
    feedback.touch(PixelTouch.tap);
    await pumpEventQueue();
    expect(heard(), isEmpty);
    expect(ticks, [_tick]);

    await container.read(soundEffectsProvider.notifier).set(true);
    await pumpEventQueue();
    feedback.touch(PixelTouch.tap);
    await pumpEventQueue();
    expect(heard(), ['tap']);
  });

  test('without vibration there are only sounds', () async {
    (await start(preferences: {'feedback.vibration': false}))
      ..touch(PixelTouch.tap)
      ..touch(PixelTouch.step);
    await pumpEventQueue();
    expect(heard(), ['tap']);
    expect(ticks, isEmpty);
  });

  group('is silent and still', () {
    Future<void> expectStill(GameFeedback feedback) async {
      expect(player().prepared, isEmpty, reason: 'cut off and let go');
      for (final cue in GameCue.values) {
        now = now.add(const Duration(seconds: 1));
        feedback.play(cue);
      }
      feedback
        ..touch(PixelTouch.step)
        ..sampleTick();
      await feedback.sampleSound();
      await pumpEventQueue();
      expect(heard(), isEmpty);
      expect(ticks, isEmpty);
    }

    test('while a night is open, and answers again afterwards', () async {
      final feedback = await start();
      expect(player().prepared, hasLength(GameCue.values.length));

      final nights = container.read(nightRepositoryProvider);
      await nights.open(openNight());
      await pumpEventQueue();
      await expectStill(feedback);

      await nights.change('night', (night) => night.close(now));
      await pumpEventQueue();
      feedback.touch(PixelTouch.tap);
      await pumpEventQueue();
      expect(heard(), ['tap']);
    });

    test('when the app starts again during a night', () async {
      await expectStill(await start(night: openNight()));
    });

    test('before it is known whether a night is open', () async {
      container = await createTestContainer(startup: [feedbackProvider]);
      await expectStill(container.read(feedbackProvider));
    });

    test('while the alarm rings', () async {
      final feedback = await start();
      final alarm = container.read(gentleAlarmProvider) as FakeGentleAlarm;
      final ring = DateTime.utc(2026, 6, 2, 7);
      alarm.toInstant = (_) => ring;
      await alarm.schedule(
        AlarmPlan(
          nightId: 'night',
          wakeAt: WallTime(2026, 6, 2, 7, 0),
          text: AlarmText(title: '', stopLabel: '', snoozeLabel: ''),
        ),
      );
      await pumpEventQueue();
      expect(player().prepared, isNotEmpty, reason: 'only set so far');

      now = ring;
      alarm.tick();
      await pumpEventQueue();
      expect(
        container.read(alarmStatusProvider).value?.phase,
        AlarmPhase.ringing,
      );
      await expectStill(feedback);

      await alarm.stop();
      await pumpEventQueue();
      expect(player().prepared, isNotEmpty);
    });

    test('while something is recorded', () async {
      for (final status in [
        RecordingStatus.recording,
        RecordingStatus.paused,
      ]) {
        await expectStill(await start(recording: status));
      }
    });
  });

  test('stays out of the rain, but can still be felt', () async {
    final feedback = await start();
    final ambient = container.read(ambientPlayerProvider);
    await ambient.play({
      AmbientSound.rain: 0.5,
    }, notice: AmbientNotice(title: '', message: '', actionLabel: ''));
    await pumpEventQueue();
    feedback.touch(PixelTouch.tap);
    await pumpEventQueue();
    expect(player().prepared, isEmpty);
    expect(heard(), isEmpty);
    expect(ticks, [_tick]);

    await ambient.stop();
    await pumpEventQueue();
    feedback.touch(PixelTouch.tap);
    await pumpEventQueue();
    expect(heard(), ['tap']);
  });

  test('coins that come in can be heard, spent ones cannot', () async {
    await start();
    await pay('a', 20, CoinReason.quest);
    expect(heard(), ['coins']);
    now = now.add(const Duration(seconds: 5));
    await pay('b', -5, CoinReason.decoration);
    expect(heard(), ['coins']);
  });

  test('what was there at the start makes no sound', () async {
    await start();
    await pay('a', 20, CoinReason.quest);
    player().played.clear();
    container
      ..invalidate(feedbackProvider)
      ..read(feedbackProvider);
    await pumpEventQueue();
    expect(heard(), isEmpty);
  });

  test('is quiet while the user is in another app', () async {
    await start();
    leaveApp();
    await pay('a', 20, CoinReason.quest);
    expect(heard(), isEmpty);
    expect(ticks, isEmpty);
  });

  test('of two things at once, only the more special one is heard', () async {
    final feedback = await start()
      ..play(GameCue.bell)
      ..play(GameCue.coins)
      // A finger always gets its answer.
      ..play(GameCue.tap);
    await pumpEventQueue();
    expect(heard(), ['bell', 'tap']);

    now = now.add(GameFeedback.oneMoment);
    feedback
      ..play(GameCue.coins)
      ..play(GameCue.bell);
    await pumpEventQueue();
    expect(heard(), ['bell', 'tap', 'coins', 'bell']);
  });

  test('waits for the sounds to load, but not after a tap', () async {
    final feedback = await start();
    await player().release();
    feedback
      ..touch(PixelTouch.tap)
      ..play(GameCue.bell);
    await pumpEventQueue();
    await player().prepare([for (final cue in GameCue.values) cue.asset]);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(heard(), ['bell']);
  });

  test('guests ring the bell in the morning', () async {
    container = await arrivalsContainer(now: () => now, nights: [openNight()])
      ..startSettler()
      ..listen(feedbackProvider, (_, _) {});
    await pumpEventQueue();
    now = plannedNight().wakeTime;
    final nights = container.read(nightRepositoryProvider);
    await nights.change('night', (night) => night.close(now));
    await pumpEventQueue(times: 100);
    // Coins that came a moment before may be heard too, but never after it.
    expect(heard().last, 'bell');
  });

  test('the same guests ring again the next morning', () async {
    container =
        await arrivalsContainer(
            now: () => now,
            catalog: () => GuestCatalog([testCatalog.profiles.first]),
          )
          ..startSettler()
          ..listen(feedbackProvider, (_, _) {});
    await pumpEventQueue();
    final nights = container.read(nightRepositoryProvider);
    for (final day in [0, 1]) {
      final plan = plannedNight(day);
      now = plan.bedtime;
      await nights.open(Night.open(id: 'night $day', plan: plan, at: now));
      await pumpEventQueue();
      now = plan.wakeTime;
      await nights.change('night $day', (night) => night.close(now));
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(heard().where((name) => name == 'bell'), hasLength(day + 1));
    }
  });

  group('while the recording of the night is being stopped', () {
    /// Gets up early after a recorded night.
    Future<void> getUp() async {
      container = await arrivalsContainer(
        now: () => now,
        preferences: {'recording.enabled': true},
      );
      (container.read(nightRecorderProvider) as FakeNightRecorder)
        ..permission = MicrophonePermission.granted
        ..stopTime = const Duration(milliseconds: 250);
      container
        ..listen(nightKeeperProvider, (_, _) {})
        ..startSettler()
        ..listen(feedbackProvider, (_, _) {});
      await pumpEventQueue();
      await container.read(nightRepositoryProvider).open(openNight());
      await pumpEventQueue(times: 100);
      expect(container.read(nightRecordingProvider), RecordingStatus.recording);

      now = plannedNight().wakeTime.subtract(const Duration(minutes: 20));
      await container.read(nightKeeperProvider).close('night');
      await pumpEventQueue(times: 100);
      expect(container.read(nightRecordingProvider), RecordingStatus.recording);
      expect(
        await container.read(nightRepositoryProvider).watchLastArrivals().first,
        isNotEmpty,
      );
      expect(heard(), isEmpty);
    }

    test('the bell waits, and only the bell is heard', () async {
      await getUp();
      await Future<void>.delayed(const Duration(milliseconds: 600));
      expect(heard(), ['bell']);
    });

    test('the bell stays silent if the inn opens again', () async {
      await getUp();
      final plan = plannedNight(1);
      await container
          .read(nightRepositoryProvider)
          .open(Night.open(id: 'next', plan: plan, at: plan.bedtime));
      await Future<void>.delayed(const Duration(milliseconds: 600));
      expect(heard(), isEmpty);
    });

    test('the bell stays silent if the app is left', () async {
      await getUp();
      leaveApp();
      await Future<void>.delayed(const Duration(milliseconds: 600));
      expect(heard(), isEmpty);
    });
  });

  group('settings', () {
    Future<void> open(
      WidgetTester tester, {
      Map<String, Object> preferences = const {},
    }) async {
      container = await createTestContainer(
        preferences: preferences,
        startup: [feedbackProvider],
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const SizedBox(),
            routes: [
              settingsRoute([soundEffectsItem, vibrationItem, lessMotionItem]),
            ],
          ),
        ],
      );
      await pumpApp(tester, container, location: '/settings');
      await tester.pumpAndSettle();
    }

    testWidgets('show both switches', (tester) async {
      await open(tester);
      await expectLater(
        find.byType(WidgetsApp),
        matchesGoldenFile('goldens/settings.png'),
      );
    });

    testWidgets('turning the sounds on plays one', (tester) async {
      await open(
        tester,
        preferences: {'feedback.sounds': false, 'feedback.vibration': false},
      );
      await tester.tap(find.text('Sound effects'));
      await tester.pumpAndSettle();
      expect(container.read(soundEffectsProvider), isTrue);
      expect(heard(), ['switchOn']);
      expect(ticks, isEmpty);
    });

    testWidgets('turning vibration on is felt once', (tester) async {
      await open(tester, preferences: {'feedback.vibration': false});
      await tester.tap(find.text('Vibration'));
      await tester.pumpAndSettle();
      expect(container.read(vibrationProvider), isTrue);
      expect(ticks, [_tick]);
      expect(heard(), ['switchOn']);
    });

    testWidgets('mute at once', (tester) async {
      await open(tester);
      await tester.tap(find.text('Sound effects'));
      await tester.pumpAndSettle();
      expect(container.read(soundEffectsProvider), isFalse);
      expect(player().prepared, isEmpty);
      await tester.tap(find.text('Less motion'));
      await tester.pumpAndSettle();
      expect(heard(), ['switchOff']);
    });
  });
}
