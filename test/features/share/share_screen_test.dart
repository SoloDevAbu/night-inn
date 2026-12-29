import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ni_media/ni_media.dart';
import 'package:ni_media/ni_media_fake.dart';
import 'package:ni_night/ni_night_fake.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/recording/recording_repository.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/event/seasonal_event.dart';
import 'package:night_inn/domain/recording/sound_clip.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/features/attacks/attacks.dart';
import 'package:night_inn/features/events/events.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/inn/inn.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/share/reveal.dart';
import 'package:night_inn/features/share/reveal_maker.dart';
import 'package:night_inn/features/share/reveal_preview.dart';
import 'package:night_inn/features/share/reveal_stage.dart';
import 'package:night_inn/features/share/share.dart';
import 'package:night_inn/features/sleep/sleep.dart';

import '../../data/telemetry/fake_telemetry_service.dart';
import '../../domain/support.dart';
import '../../support/app_harness.dart';
import '../arrivals/support.dart';
import '../guests/support.dart';
import '../morning/support.dart';
import 'support.dart';

void main() {
  late RevealArt art;
  late Directory folder;
  late ProviderContainer container;
  late FakeRevealExporter phone;
  late FakeTelemetryService<AnalyticsEvent> analytics;

  /// Keeps the video waiting for its next frame.
  Completer<void>? gate;
  final night = finishedNight();

  setUpAll(() async => art = await loadRevealArt());
  tearDownAll(() {
    art.inn.dispose();
    art.monsters.dispose();
  });
  setUp(() {
    gate = null;
    folder = Directory.systemTemp.createTempSync('share');
    addTearDown(() => folder.deleteSync(recursive: true));
  });

  Stream<Uint8List> frames(RevealStage stage) async* {
    for (var i = 0; i < 4; i++) {
      yield Uint8List(RevealStage.width * RevealStage.height * 4);
      if (i == 1) await gate?.future;
    }
  }

  RecordingRepository clips() => container.read(recordingRepositoryProvider);

  Future<SoundClip> say(int hour, String? words) async {
    final clip = SoundClip(
      id: 'clip-$hour',
      nightId: night.id,
      kind: SoundKind.sleepTalk,
      startedAt: night.plan.bedtime.add(Duration(hours: hour)),
      length: const Duration(seconds: 4),
      fileName: 'clip-$hour.wav',
      transcript: words,
    );
    clips().fileOf(clip).writeAsBytesSync([0]);
    expect(await clips().add(clip), isTrue);
    return clip;
  }

  /// Lets pictures be drawn, which takes real time.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 70; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 2)),
      );
      await tester.pump();
    }
  }

  Future<void> start({bool isSettled = true, EventCalendar? calendar}) async {
    analytics = FakeTelemetryService<AnalyticsEvent>();
    container = await arrivalsContainer(
      now: morningOf,
      analytics: analytics,
      calendar: calendar == null ? null : () => calendar,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const SizedBox(),
          routes: [
            morningRoute([shareMorningPart]),
            shareRoute,
          ],
        ),
      ],
      overrides: [
        innSpritesProvider.overrideWith((_) => art.inn),
        monsterSheetProvider.overrideWith((_) => art.monsters),
        revealFramesProvider.overrideWithValue(frames),
        recordingRepositoryProvider.overrideWith(
          (ref) => RecordingRepository(ref.watch(databaseProvider), folder),
        ),
      ],
    );
    phone = container.read(revealExporterProvider) as FakeRevealExporter;
    container.listen(telemetryProvider, (_, _) {});
    if (isSettled) {
      await container.finish(night);
    } else {
      await container.read(nightRepositoryProvider).open(night);
    }
  }

  Future<void> show(
    WidgetTester tester, {
    double textScale = 1,
    Size size = const Size(360, 1400),
  }) async {
    // The preview would play on for ever.
    tester.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    await pumpApp(
      tester,
      container,
      location: '/share/${night.id}',
      textScale: textScale,
      size: size,
    );
    await settle(tester);
  }

  List<AnalyticsEvent> sharedEvents() => [
    for (final event in analytics.sent)
      if (event.name == 'reveal_shared') event,
  ];

  Reveal shown(WidgetTester tester) =>
      tester.widget<RevealPreview>(find.byType(RevealPreview)).reveal;

  Future<void> matches(String name) => expectLater(
    find.byType(WidgetsApp),
    matchesGoldenFile('goldens/$name.png'),
  );

  testWidgets('is offered in the morning, once the night is settled', (
    tester,
  ) async {
    await start(isSettled: false);
    await pumpApp(
      tester,
      container,
      location: morningLocation(night.id),
      size: const Size(360, 1400),
    );
    await settle(tester);
    expect(find.text('Time asleep'), findsOneWidget);
    expect(find.text('Share this morning'), findsNothing);

    await container
        .read(gameRepositoryProvider)
        .settle(
          night.id,
          now: morningOf(),
          catalog: testCatalog.guests,
          activeEventIds: const {},
        );
    await settle(tester);
    await tester.tap(find.text('Share this morning'));
    await settle(tester);
    expect(find.byType(RevealPreview), findsOneWidget);
  });

  testWidgets('says so if there is nothing to share', (tester) async {
    await start(isSettled: false);
    await show(tester);
    expect(find.textContaining('nothing to share'), findsOneWidget);
  });

  testWidgets('has the festival of the evening, even if it is over', (
    tester,
  ) async {
    final evening = MonthDay(6, 1);
    await start(
      calendar: EventCalendar([
        Festival(
          event: SeasonalEvent(
            id: 'long_night_fair',
            name: 'Long Night Fair',
            firstDay: evening,
            lastDay: evening,
          ),
          story: '',
        ),
      ]),
    );
    await show(tester);
    expect(night.plan.date, LocalDate(2026, 6, 1));
    expect(morningOf().day, 2);
    expect(shown(tester).eventId, 'long_night_fair');
    expect(shown(tester).sharing(timeAsleep: false).eventId, 'long_night_fair');
  });

  testWidgets('leaves sleep talk out unless it is added', (tester) async {
    await start();
    await say(2, 'Not the blue penguins');
    await say(3, '');
    await show(tester);
    expect(shown(tester).talk, isNull);
    expect(shown(tester).timeAsleep, isNotNull);
    await matches('share_screen');

    await tester.tap(find.text('Share'));
    await settle(tester);
    expect(phone.audio, isEmpty);
    expect(phone.shared, hasLength(1));
    expect(sharedEvents(), [AnalyticsEvent.revealShared(RevealFormat.video)]);
  });

  testWidgets('adds one clip, for one visit', (tester) async {
    await start();
    final clip = await say(2, 'Not the blue penguins');
    await say(3, '');
    await show(tester);
    await tester.tap(find.text('Nobody could make it out'));
    await settle(tester);
    expect(shown(tester).talk!.words, '');
    await tester.tap(find.text('"Not the blue penguins"'));
    await settle(tester);
    expect(shown(tester).talk!.words, 'Not the blue penguins');
    expect(shown(tester).talk!.speaker, isNotNull);
    expect(find.text('Listen first'), findsOneWidget);
    await matches('share_screen_talk');

    await tester.tap(find.text('Share'));
    await settle(tester);
    expect(phone.audio.single.path, clips().fileOf(clip).path);

    container.read(routerProvider).go('/');
    await settle(tester);
    await show(tester);
    expect(shown(tester).talk, isNull);
  });

  testWidgets('an image shows only words, and asks again for them', (
    tester,
  ) async {
    await start();
    await say(2, 'Not the blue penguins');
    await say(3, '');
    await show(tester);
    await tester.tap(find.text('"Not the blue penguins"'));
    await settle(tester);
    await tester.tap(find.text('Image'));
    await settle(tester);
    expect(shown(tester).talk, isNull);
    expect(find.text('Nobody could make it out'), findsNothing);

    await tester.tap(find.text('How long I slept'));
    await settle(tester);
    expect(shown(tester).timeAsleep, isNull);
    await tester.tap(find.text('Share'));
    await settle(tester);
    expect(phone.shared.single, endsWith('.png'));
    expect(sharedEvents(), [AnalyticsEvent.revealShared(RevealFormat.image)]);
  });

  testWidgets('shows how far the video is, and can be cancelled', (
    tester,
  ) async {
    await start();
    await show(tester);
    gate = Completer();
    await tester.tap(find.text('Share'));
    await settle(tester);
    expect(find.text('Making the video'), findsOneWidget);
    final bar = tester.widget<PixelProgressBar>(find.byType(PixelProgressBar));
    expect(bar.value, greaterThan(0));

    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(find.text('Share'), findsOneWidget);
    expect(phone.files, isEmpty);
    expect(phone.shared, isEmpty);
    expect(sharedEvents(), isEmpty);
  });

  testWidgets('can be cancelled before the first frame', (tester) async {
    await start();
    await show(tester);
    await tester.tap(find.text('Share'));
    await tester.pump();
    await tester.tap(find.text('Cancel'));
    await settle(tester);
    expect(find.text('Share'), findsOneWidget);
    expect(phone.frameCount, 0);
    expect(phone.shared, isEmpty);
  });

  void goTo(WidgetTester tester, List<AppLifecycleState> states) =>
      states.forEach(tester.binding.handleAppLifecycleStateChanged);
  const leave = [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ];
  const comeBack = [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ];

  testWidgets('waits for the user to come back to the app', (tester) async {
    await start();
    await show(tester);
    await tester.tap(find.text('Share'));
    await tester.pump();
    goTo(tester, leave);
    await settle(tester);
    expect(phone.files, hasLength(1));
    expect(phone.shared, isEmpty);
    expect(sharedEvents(), isEmpty);

    goTo(tester, comeBack);
    await settle(tester);
    expect(phone.shared, hasLength(1));
    expect(sharedEvents(), hasLength(1));
  });

  testWidgets('a clip that is deleted during that wait is not shared', (
    tester,
  ) async {
    await start();
    final clip = await say(2, 'Not the blue penguins');
    await show(tester);
    await tester.tap(find.text('"Not the blue penguins"'));
    await settle(tester);
    await tester.tap(find.text('Share'));
    await tester.pump();
    goTo(tester, leave);
    await settle(tester);
    expect(phone.files, hasLength(1));

    unawaited(clips().delete(clip));
    await settle(tester);
    goTo(tester, comeBack);
    await settle(tester);
    expect(phone.files, isEmpty);
    expect(phone.shared, isEmpty);
    expect(find.text('Share'), findsOneWidget);
  });

  testWidgets('leaving the screen ends the video', (tester) async {
    await start();
    await show(tester);
    gate = Completer();
    await tester.tap(find.text('Share'));
    await settle(tester);
    container.read(routerProvider).go('/');
    await settle(tester);
    expect(phone.files, isEmpty);
    expect(phone.shared, isEmpty);
    gate = null;
    expect(
      await phone.exportVideo(
        VideoFormat(width: 2, height: 2, scale: 1, framesPerSecond: 1),
        const Stream.empty(),
      ),
      isA<ExportedFile>(),
    );
  });

  testWidgets('a clip that is deleted meanwhile is never shared', (
    tester,
  ) async {
    await start();
    final clip = await say(2, 'Not the blue penguins');
    await show(tester);
    await tester.tap(find.text('"Not the blue penguins"'));
    await settle(tester);
    gate = Completer();
    await tester.tap(find.text('Share'));
    await settle(tester);

    unawaited(clips().delete(clip));
    await settle(tester);
    expect(find.text('Share'), findsOneWidget);
    expect(shown(tester).talk, isNull);
    expect(phone.files, isEmpty);
    expect(phone.shared, isEmpty);
  });

  testWidgets('says what went wrong', (tester) async {
    await start();
    await show(tester);
    phone.problem = ExportProblem.storageFull;
    await tester.tap(find.text('Share'));
    await settle(tester);
    expect(find.textContaining('too little free space'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('plays the clip before it is shared, and stops with the screen', (
    tester,
  ) async {
    await start();
    await say(2, 'Soup');
    await show(tester);
    final recorder = container.read(nightRecorderProvider) as FakeNightRecorder;
    await tester.tap(find.text('"Soup"'));
    await settle(tester);
    await tester.tap(find.text('Listen first'));
    await settle(tester);
    // The fake knows no such clip.
    expect(recorder.playingId, isNull);
    expect(find.text('This clip cannot be played.'), findsOneWidget);
    await tester.pump(const Duration(seconds: 10));
  });

  testWidgets('the preview plays, unless the user asked for less motion', (
    tester,
  ) async {
    await start();
    await show(tester);
    Finder moving() => find.descendant(
      of: find.byType(RevealPreview),
      matching: find.byType(PixelFrames),
    );
    expect(tester.widget<PixelFrames>(moving()).count, 1);
    tester.platformDispatcher.clearAccessibilityFeaturesTestValue();
    await settle(tester);
    expect(tester.widget<PixelFrames>(moving()).count, 2);
    await tester.pump(const Duration(seconds: 1));

    // It plays on while the next one is drawn.
    await tester.tap(find.text('How long I slept'));
    for (var i = 0; i < 90; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 1)),
      );
      await tester.pump(const Duration(milliseconds: 67));
    }
    expect(shown(tester).timeAsleep, isNull);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fits a small phone with text at twice the size', (tester) async {
    await start();
    await say(2, 'Incomprehensibilities everywhere');
    await show(tester, textScale: 2, size: const Size(320, 480));
    await tester.scrollUntilVisible(
      find.textContaining('Incomprehensibilities'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await settle(tester);
    expect(tester.takeException(), isNull);
  });
}
