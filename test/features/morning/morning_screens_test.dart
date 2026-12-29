import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ni_night/ni_night.dart' as native;
import 'package:ni_night/ni_night_fake.dart';
import 'package:night_inn/data/night/night_result.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/recording/recording_repository.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/recording/sound_clip.dart';
import 'package:night_inn/features/guests/guests.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/morning/morning.dart';
import 'package:night_inn/features/morning/morning_story.dart';
import 'package:night_inn/features/morning/morning_strings.dart';
import 'package:night_inn/features/morning/story_book.dart';
import 'package:night_inn/features/morning/story_server.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/settings/settings.dart';
import 'package:night_inn/features/sleep/sleep.dart';
import 'package:night_inn/features/transcripts/transcripts.dart';

import '../../domain/support.dart';
import '../../support/app_harness.dart';
import '../arrivals/support.dart';
import '../guests/support.dart';
import 'support.dart';

void main() {
  late DateTime now;
  late Directory folder;
  late FakeStoryServer server;
  late ProviderContainer container;
  late TestGuestAssets assets;
  late PixelSpriteSheet staff;
  final book = StoryBook.parse(
    File('assets/content/stories/stories.json').readAsStringSync(),
  );
  final night = finishedNight();

  setUpAll(() async {
    assets = await testGuestAssets();
    staff = await PixelSpriteSheet.load('assets/sprites/staff.json');
  });
  tearDownAll(() => staff.dispose());

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 12; i++) {
      await tester.pump();
    }
  }

  FakeNightRecorder recorder() =>
      container.read(nightRecorderProvider) as FakeNightRecorder;
  RecordingRepository clips() => container.read(recordingRepositoryProvider);

  setUp(() async {
    now = morningOf();
    server = FakeStoryServer();
    folder = Directory.systemTemp.createTempSync('morning');
    addTearDown(() => folder.deleteSync(recursive: true));
  });

  /// The user says something, of which a clip is kept.
  Future<SoundClip> say(
    int hours, {
    String? words,
    SoundKind kind = SoundKind.sleepTalk,
  }) async {
    final morning = now;
    now = night.plan.bedtime.add(Duration(hours: hours, minutes: 12));
    final sound = recorder().hear(native.SoundKind.speech)!;
    final clip = SoundClip(
      id: sound.id,
      nightId: night.id,
      kind: kind,
      startedAt: now,
      length: const Duration(seconds: 4),
      fileName: '${sound.id}.wav',
      transcript: words,
    );
    clips().fileOf(clip).writeAsBytesSync([0]);
    expect(await clips().add(clip), isTrue);
    now = morning;
    return clip;
  }

  /// Makes the app. What [prepare] adds is there when the night is settled.
  Future<void> start({
    Night? of,
    bool isSettled = true,
    bool isWriting = false,
    FutureOr<StoryServer?> Function()? connect,
    Future<StoryBook> Function()? loadBook,
    Map<String, Object> preferences = const {
      'morning.ai_stories': true,
      'morning.ai_stories_answered': true,
    },
    List<Override> overrides = const [],
    Future<void> Function()? prepare,
  }) async {
    final night = of ?? finishedNight();
    container = await arrivalsContainer(
      now: () => now,
      preferences: preferences,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const SizedBox(),
          routes: [
            morningRoute([storyMorningPart, sleepTalkMorningPart]),
            settingsRoute([aiStoriesItem]),
            GoRoute(
              path: 'recording',
              builder: (_, _) => const Text('clips', textDirection: .ltr),
            ),
          ],
        ),
      ],
      overrides: [
        guestAssetsProvider.overrideWithValue(assets),
        staffSheetProvider.overrideWith((_) => staff),
        storyServerProvider.overrideWith(
          (_) => connect == null ? server : connect(),
        ),
        storyBookProvider.overrideWith((_) => loadBook?.call() ?? book),
        sleepTalkWriterProvider.overrideWithBuild((_, _) => isWriting),
        recordingRepositoryProvider.overrideWith(
          (ref) => RecordingRepository(ref.watch(databaseProvider), folder),
        ),
        ...overrides,
      ],
    );
    final morning = now;
    now = night.plan.bedtime;
    recorder().permission = native.MicrophonePermission.granted;
    await recorder().start(
      native.RecordingPlan(
        nightId: night.id,
        until: night.plan.wakeTime,
        maxClipBytes: 1000,
        notice: native.RecordingNotice(title: '', message: '', actionLabel: ''),
      ),
    );
    now = morning;
    await prepare?.call();
    if (isSettled) {
      await container.finish(night);
    } else {
      await container.read(nightRepositoryProvider).open(night);
    }
  }

  Future<void> show(
    WidgetTester tester, {
    String? location,
    double textScale = 1,
    Size size = const Size(360, 1500),
  }) async {
    await pumpApp(
      tester,
      container,
      location: location ?? morningLocation(night.id),
      textScale: textScale,
      size: size,
    );
    await settle(tester);
    // The pictures are decoded outside of the test's own time.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await settle(tester);
  }

  Future<void> delete(WidgetTester tester, SoundClip clip) async {
    // Deleting the file takes real time, and the database test time.
    final deleting = clips().delete(clip);
    for (var i = 0; i < 10; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 5)),
      );
      await tester.pump();
    }
    expect(await deleting, isTrue);
    await settle(tester);
  }

  Future<void> matches(String name) => expectLater(
    find.byType(WidgetsApp),
    matchesGoldenFile('goldens/$name.png'),
  );

  /// Who came that night.
  Future<List<String>> arrivals() async => [
    for (final id in (await container.result(night))!.guestIds)
      testCatalog[id]!.guest.name,
  ];

  group('the story', () {
    testWidgets('is told by the innkeeper and says that it is by an AI', (
      tester,
    ) async {
      server
        ..story =
            'The grandfather clock hummed all night and denies it. You '
            'slept like a cat on a warm oven. I saved you the good jam.'
        ..gate = Completer();
      await start();
      await show(tester);
      expect(find.textContaining('spectacles'), findsOneWidget);
      expect(find.textContaining('Written by an AI'), findsNothing);

      server.gate!.complete();
      await settle(tester);
      expect(find.text(server.story!), findsOneWidget);
      expect(find.textContaining('Written by an AI'), findsOneWidget);
      expect(find.text('Overheard that night'), findsNothing);
    });

    testWidgets('by an AI can be reported', (tester) async {
      await start();
      await show(tester);
      await tester.tap(find.text(MorningStrings.report));
      await settle(tester);
      await tester.tap(find.text('Cancel'));
      await settle(tester);
      expect(server.reports, isEmpty);

      for (final (canReport, answer) in [
        (false, MorningStrings.reportFailed),
        (true, MorningStrings.reported),
      ]) {
        server
          ..canReport = canReport
          ..reports.clear();
        await tester.tap(find.text(MorningStrings.report));
        await settle(tester);
        await tester.tap(find.text(MorningStrings.reportConfirm));
        await settle(tester);
        expect(server.reports, [server.story]);
        expect(find.text(answer), findsOneWidget);
        await tester.pump(const Duration(seconds: 6));
        await settle(tester);
      }
    });

    testWidgets('comes from the book without a server', (tester) async {
      server.story = null;
      await start();
      await show(tester);
      expect(find.text('From the innkeeper'), findsOneWidget);
      expect(find.textContaining('spectacles'), findsNothing);
      expect(find.textContaining('Written by an AI'), findsNothing);
      expect(find.text(MorningStrings.report), findsNothing);
      await matches('story');
    });

    testWidgets('waits until the night is settled', (tester) async {
      await start(isSettled: false);
      await show(tester);
      expect(find.byType(PixelPanel), findsWidgets);
      expect(find.text('From the innkeeper'), findsNothing);
      expect(server.requests, isEmpty);
    });

    testWidgets('has an excuse if the book cannot be read', (tester) async {
      server.story = null;
      await start(
        loadBook: () => Future.error(const FormatException('broken')),
      );
      final report = FlutterError.onError;
      FlutterError.onError = (_) {};
      await show(tester);
      FlutterError.onError = report;
      expect(find.textContaining('the cat is sitting on it'), findsOneWidget);
    });
  });

  group('asks before anything is sent', () {
    testWidgets('and takes yes from the next night on', (tester) async {
      await start(preferences: const {});
      await show(tester);
      expect(find.textContaining('Claude, an AI made by'), findsOneWidget);
      expect(server.requests, isEmpty);
      await matches('question');

      await tester.tap(find.text('Yes, from the next night'));
      await settle(tester);
      expect(find.textContaining('May an AI'), findsNothing);
      expect(container.read(aiStoriesProvider), isTrue);
      expect(server.requests, isEmpty);
    });

    testWidgets('and takes no for an answer', (tester) async {
      await start(preferences: const {});
      await show(tester);
      await tester.tap(find.text('No, keep the book'));
      await settle(tester);
      expect(find.textContaining('May an AI'), findsNothing);
      expect(container.read(aiStoriesProvider), isFalse);
      expect(container.read(aiStoriesAnsweredProvider), isTrue);
    });

    testWidgets('but not without a server', (tester) async {
      await start(preferences: const {}, connect: () => null);
      await show(tester);
      expect(find.text('From the innkeeper'), findsOneWidget);
      expect(find.textContaining('May an AI'), findsNothing);
    });
  });

  group('sleep talk', () {
    testWidgets('is repeated by a guest who came, with the real clip', (
      tester,
    ) async {
      late SoundClip clip;
      await start(
        prepare: () async {
          clip = await say(3, words: 'Not the blue penguins, Susan');
          await say(4, words: '');
          await say(5, kind: SoundKind.snoring);
        },
      );
      await show(tester);
      expect(find.text('"Not the blue penguins, Susan"'), findsOneWidget);
      expect(find.textContaining('nobody could make it out'), findsOneWidget);
      expect(find.text('Play, 4 s'), findsNWidgets(2));
      final speaker = tester
          .widgetList<Text>(find.textContaining(', at 2:12 AM'))
          .single
          .data!
          .split(', at')
          .first;
      expect(await arrivals(), contains(speaker));
      await matches('sleep_talk');

      final handle = tester.ensureSemantics();
      expect(
        find.bySemanticsLabel(RegExp('Play what you said at 2:12 AM')),
        findsOneWidget,
      );
      handle.dispose();

      await tester.tap(find.text('Play, 4 s').first);
      await tester.pump();
      expect(recorder().playingId, clip.id);
      expect(find.text('Stop'), findsOneWidget);
      recorder().finishClip();
      await settle(tester);
      expect(find.text('Stop'), findsNothing);
    });

    testWidgets('plays one clip at a time, and stops with the screen', (
      tester,
    ) async {
      await start(
        prepare: () async {
          await say(1, words: 'One');
          await say(2, words: 'Two');
        },
      );
      await show(tester);
      await tester.tap(find.text('Play, 4 s').first);
      await tester.pump();
      await tester.tap(find.text('Play, 4 s'));
      await settle(tester);
      expect(recorder().playingId, 'sound-2');
      expect(find.text('Stop'), findsOneWidget);
      await tester.tap(find.text('Stop'));
      await settle(tester);
      expect(recorder().playingId, isNull);

      await tester.tap(find.text('Play, 4 s').last);
      await tester.pump();
      container.read(routerProvider).go('/');
      await tester.pumpAndSettle();
      expect(recorder().playingId, isNull);
    });

    testWidgets('says so if a clip is gone', (tester) async {
      await start(
        prepare: () async {
          final clip = await say(1, words: 'One');
          await recorder().deleteClip(clip.id);
        },
      );
      await show(tester);
      await tester.tap(find.text('Play, 4 s'));
      await settle(tester);
      expect(find.text('This clip cannot be played.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
    });

    testWidgets('shows a text once it is written, and forgets deleted clips', (
      tester,
    ) async {
      late SoundClip clip;
      await start(isWriting: true, prepare: () async => clip = await say(2));
      await show(tester);
      expect(find.textContaining('still writing'), findsOneWidget);

      await clips().saveTranscript(clip.id, 'More soup');
      await settle(tester);
      expect(find.text('"More soup"'), findsOneWidget);

      await delete(tester, clip);
      expect(find.text('Overheard that night'), findsNothing);
    });

    testWidgets('shows three clips first, and leads to all recordings', (
      tester,
    ) async {
      await start(
        prepare: () async {
          for (var hour = 1; hour <= 5; hour++) {
            await say(hour, words: 'Number $hour');
          }
        },
      );
      await show(tester, size: const Size(360, 2400));
      expect(find.textContaining('"Number'), findsNWidgets(3));
      await tester.tap(find.text('Show 2 more'));
      await settle(tester);
      expect(find.textContaining('"Number'), findsNWidgets(5));
      expect(find.textContaining('more'), findsNothing);

      await tester.tap(find.text('All recordings'));
      await tester.pumpAndSettle();
      expect(find.text('clips'), findsOneWidget);
    });

    testWidgets('is quiet and up to date after a visit to all recordings', (
      tester,
    ) async {
      late SoundClip clip;
      await start(
        prepare: () async {
          clip = await say(1, words: 'One');
          await say(2, words: 'Two');
        },
      );
      await show(tester);
      await tester.tap(find.text('Play, 4 s').first);
      await tester.pump();
      expect(recorder().playingId, clip.id);
      await tester.tap(find.text('All recordings'));
      await tester.pumpAndSettle();
      expect(recorder().playingId, isNull);

      await delete(tester, clip);
      container.read(routerProvider).pop();
      await tester.pumpAndSettle();
      expect(find.text('"One"'), findsNothing);
      expect(find.text('"Two"'), findsOneWidget);
    });

    testWidgets('is repeated by the innkeeper if no guest ever came', (
      tester,
    ) async {
      final empty = finishedNight(asleep: const Duration(hours: 1), slips: 8);
      await start(
        of: empty,
        prepare: () => say(0, words: 'Hello'),
      );
      expect(await arrivals(), isEmpty);
      await show(tester);
      expect(find.text('The innkeeper, at 11:12 PM'), findsOneWidget);
    });

    testWidgets('waits until the night is settled', (tester) async {
      await start(isSettled: false, prepare: () => say(1, words: 'One'));
      await show(tester);
      expect(find.text('"One"'), findsNothing);
    });
  });

  test('those who came before listen when nobody new arrives', () async {
    final score = NightScore.of(night);
    final record = NightRecord(
      night,
      NightResult(
        score: score,
        total: score.total,
        grade: score.grade,
        guestIds: const [],
        coins: 5,
        settledAt: morningOf(),
      ),
    );
    final guests = testCatalog.guests.take(3).toList();
    final book = GuestBook()
        .welcome(guests[1].id, night.plan.date.addDays(-2))
        .welcome(guests[2].id, night.plan.date.addDays(1));
    expect(listenersOf(record, catalog: testCatalog.guests, book: book), [
      guests[1],
    ]);
  });

  testWidgets('fits a small phone with text at twice the size', (tester) async {
    await start(
      prepare: () => say(3, words: 'Incomprehensibilities everywhere'),
    );
    await show(tester, textScale: 2, size: const Size(320, 480));
    await tester.scrollUntilVisible(
      find.text('All recordings'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await settle(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('stories by AI are switched off in the settings', (tester) async {
    await start();
    await show(tester, location: '/settings', size: const Size(360, 560));
    await matches('setting');
    await tester.tap(find.text('Morning stories by AI'));
    await settle(tester);
    expect(container.read(aiStoriesProvider), isFalse);
  });

  testWidgets('the switch works while the server cannot be opened', (
    tester,
  ) async {
    await start(connect: () => Completer<StoryServer?>().future);
    await show(tester, location: '/settings');
    expect(find.textContaining('Not in this version'), findsNothing);
    await tester.tap(find.text('Morning stories by AI'));
    await settle(tester);
    expect(container.read(aiStoriesProvider), isFalse);
  });

  testWidgets('without a server there is nothing to switch', (tester) async {
    container = await arrivalsContainer(
      now: () => now,
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => const SizedBox(),
          routes: [
            settingsRoute([aiStoriesItem]),
          ],
        ),
      ],
    );
    await show(tester, location: '/settings');
    expect(find.textContaining('Not in this version'), findsOneWidget);
    await tester.tap(find.text('Morning stories by AI'));
    await settle(tester);
    expect(container.read(aiStoriesAnsweredProvider), isFalse);
  });
}
