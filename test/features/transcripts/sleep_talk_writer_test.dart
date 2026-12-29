import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ni_speech/ni_speech.dart';
import 'package:ni_speech/ni_speech_fake.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/recording/recording_repository.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/recording/sound_clip.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/transcripts/transcripts.dart';

import '../../support/app_harness.dart';

final _bedtime = DateTime.utc(2026, 12, 28, 17, 30);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory folder;
  late FakeSpeechToText speech;
  late ProviderContainer container;

  Future<void> start({
    AppDatabase? database,
    Map<String, Object> preferences = const {},
  }) async {
    container = await createTestContainer(
      startup: [sleepTalkWriterProvider],
      database: database,
      preferences: preferences,
      overrides: [
        recordingRepositoryProvider.overrideWith(
          (ref) => RecordingRepository(ref.watch(databaseProvider), folder),
        ),
      ],
    );
    speech = container.read(speechToTextProvider) as FakeSpeechToText;
  }

  /// The clips that the plugin was asked to turn into text.
  List<String> asked() => [
    for (final path in speech.requests) path.split('/').last,
  ];

  setUp(() async {
    folder = Directory.systemTemp.createTempSync('transcripts');
    addTearDown(() => folder.deleteSync(recursive: true));
    await start();
  });

  RecordingRepository clips() => container.read(recordingRepositoryProvider);

  /// Adds a clip in which [words] are said. Null means that it fails.
  Future<SoundClip> add(
    String id, {
    String? words,
    String nightId = 'night',
    SoundKind kind = SoundKind.sleepTalk,
    int day = 28,
  }) async {
    final clip = SoundClip(
      id: id,
      nightId: nightId,
      kind: kind,
      startedAt: DateTime.utc(2026, 12, day, 20, 0, id.codeUnitAt(0)),
      length: const Duration(seconds: 4),
      fileName: '$id.wav',
    );
    final file = clips().fileOf(clip)..writeAsBytesSync([0]);
    if (words != null) speech.texts[file.path] = words;
    expect(await clips().add(clip), isTrue);
    return clip;
  }

  Future<Map<String, String?>> transcripts() async => {
    for (final clip in await clips().loadAll()) clip.id: clip.transcript,
  };

  Future<void> settle() => pumpEventQueue(times: 100);

  Future<void> openInn() => container
      .read(nightRepositoryProvider)
      .open(
        Night.open(
          id: 'tonight',
          plan: PlannedNight(
            date: LocalDate(2026, 12, 28),
            bedtime: _bedtime,
            wakeTime: _bedtime.add(const Duration(hours: 8)),
            bedtimeOffset: Duration.zero,
            wakeOffset: Duration.zero,
          ),
          at: _bedtime,
        ),
      );

  Future<void> closeInn() => container
      .read(nightRepositoryProvider)
      .change(
        'tonight',
        (night) => night.close(_bedtime.add(const Duration(hours: 8))),
      );

  test('writes down sleep talk, and leaves snoring alone', () async {
    await add('a', words: 'No more soup, Your Majesty.');
    await add('b', words: 'Zzz', kind: SoundKind.snoring);
    await add('c', words: '');
    await settle();
    expect(await transcripts(), {
      'a': 'No more soup, Your Majesty.',
      'b': null,
      'c': '',
    });
    expect(asked(), ['a.wav', 'c.wav']);
    expect(container.read(sleepTalkWriterProvider), isFalse);
  });

  test('waits until the inn is closed', () async {
    await openInn();
    await settle();
    await add('a', words: 'Soup');
    await settle();
    expect(asked(), isEmpty);

    await closeInn();
    await settle();
    expect(await transcripts(), {'a': 'Soup'});
  });

  test('stops when the inn opens and goes on in the morning', () async {
    speech.isSlow = true;
    await add('a', words: 'Soup');
    await settle();
    expect(container.read(sleepTalkWriterProvider), isTrue);

    await openInn();
    await settle();
    expect(container.read(sleepTalkWriterProvider), isFalse);
    expect(await transcripts(), {'a': null});

    speech.isSlow = false;
    await closeInn();
    await settle();
    expect(await transcripts(), {'a': 'Soup'});
  });

  test('starts with the last night', () async {
    await openInn();
    await settle();
    await add('a', words: '1', nightId: 'old', day: 20);
    await add('b', words: '2', nightId: 'new');
    await add('c', words: '3', nightId: 'new');
    await closeInn();
    await settle();
    expect(asked(), ['b.wav', 'c.wav', 'a.wav']);
  });

  test('stops listening to a clip that is deleted', () async {
    speech.isSlow = true;
    final clip = await add('a', words: 'Soup');
    await add('b', words: 'Cake');
    await settle();
    expect(asked(), ['a.wav']);

    await clips().delete(clip);
    await settle();
    expect(asked(), ['a.wav', 'b.wav']);
    speech.finish();
    await settle();
    expect(await transcripts(), {'b': 'Cake'});
  });

  test('goes on with the others when a clip is gone', () async {
    await add('a');
    await add('b', words: 'Cake');
    await settle();
    expect(await transcripts(), {'a': null, 'b': 'Cake'});
    expect(asked(), ['a.wav', 'b.wav']);
  });

  test('stops asking a phone that cannot do it', () async {
    speech.problem = SpeechProblem.unsupported;
    await add('a', words: 'Soup');
    await add('b', words: 'Cake');
    await settle();
    expect(asked(), ['a.wav']);
    expect(await transcripts(), {'a': null, 'b': null});
  });

  test('tries a clip that fails once each start, three times', () async {
    speech.problem = SpeechProblem.failed;
    await add('a', words: 'Soup');
    await settle();
    final database = container.read(databaseProvider);
    Object? tries() =>
        container.read(settingsStoreProvider).read('transcripts.tries');

    for (var count = 1; count <= 3; count++) {
      expect(asked(), ['a.wav']);
      expect(tries(), List.filled(count, 'a'));
      expect(await transcripts(), {'a': null});
      await start(
        database: database,
        preferences: {'transcripts.tries': List.filled(count, 'a')},
      );
      speech.problem = SpeechProblem.failed;
      await settle();
    }
    expect(asked(), isEmpty);
    expect(await transcripts(), {'a': ''});
    expect(tries(), isEmpty);
  });

  void move(List<AppLifecycleState> states) => states.forEach(
    TestWidgetsFlutterBinding.instance.handleAppLifecycleStateChanged,
  );
  void hide() => move([
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]);
  void show() => move([
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]);

  test('takes the try back when the user leaves the app', () async {
    speech.isSlow = true;
    await add('a', words: 'Soup');
    await settle();
    addTearDown(show);
    hide();
    await settle();
    final store = container.read(settingsStoreProvider);
    expect(store.read('transcripts.tries'), isEmpty);
    expect(asked(), ['a.wav']);

    speech.isSlow = false;
    show();
    await settle();
    expect(await transcripts(), {'a': 'Soup'});
  });

  test('takes the try back before the phone has stopped', () async {
    speech
      ..isSlow = true
      ..isSlowToCancel = true;
    await add('a', words: 'Soup');
    await settle();
    final store = container.read(settingsStoreProvider);
    expect(store.read('transcripts.tries'), ['a']);

    addTearDown(show);
    hide();
    await settle();
    expect(container.read(sleepTalkWriterProvider), isTrue);
    expect(store.read('transcripts.tries'), isEmpty);

    speech.finish();
    await settle();
    expect(container.read(sleepTalkWriterProvider), isFalse);
    expect(store.read('transcripts.tries'), isEmpty);
    expect(await transcripts(), {'a': null});
  });

  test('works when it started before the app was attached', () async {
    addTearDown(() => move([AppLifecycleState.resumed]));
    hide();
    move([AppLifecycleState.detached]);
    await start();
    await add('a', words: 'Soup');
    await settle();
    expect(asked(), isEmpty);

    move([AppLifecycleState.resumed]);
    await settle();
    expect(await transcripts(), {'a': 'Soup'});
  });

  test('waits for memory without counting a try', () async {
    speech.problem = SpeechProblem.tooLittleMemory;
    await add('a', words: 'Soup');
    await add('b', words: 'Cake');
    await settle();
    final store = container.read(settingsStoreProvider);
    expect(store.read('transcripts.tries'), isEmpty);
    expect(asked(), ['a.wav']);

    speech.problem = null;
    hide();
    show();
    await settle();
    expect(await transcripts(), {'a': 'Soup', 'b': 'Cake'});
  });

  test('counts a try before it starts, in case it ends the app', () async {
    speech.isSlow = true;
    await add('a', words: 'Soup');
    await settle();
    final store = container.read(settingsStoreProvider);
    expect(store.read('transcripts.tries'), ['a']);

    speech.finish();
    await settle();
    expect(store.read('transcripts.tries'), isEmpty);
  });
}
