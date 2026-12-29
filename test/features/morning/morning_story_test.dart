import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/features/morning/morning_story.dart';
import 'package:night_inn/features/morning/sleep_stats.dart';

import '../../domain/support.dart';
import '../arrivals/support.dart';
import 'support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late DateTime now;
  late FakeStoryServer server;
  late ProviderContainer container;

  Future<void> start({
    Map<String, Object> preferences = const {
      'morning.ai_stories': true,
      'morning.ai_stories_answered': true,
    },
  }) async {
    container = await arrivalsContainer(
      now: () => now,
      preferences: preferences,
      overrides: [storyServerProvider.overrideWith((_) => server)],
    );
  }

  setUp(() async {
    now = morningOf();
    server = FakeStoryServer();
    await start();
  });

  Future<MorningStory> tell(Night night) =>
      container.read(morningStoryProvider(night.id).future);

  Future<List<String>> bookTexts() async => [
    for (final story in (await container.read(
      storyBookProvider.future,
    )).stories)
      story.text,
  ];

  List<String> kept() =>
      (container.read(settingsStoreProvider).read('morning.told_stories')
          as List<String>?) ??
      const [];

  test('lets the server write about last night, with numbers only', () async {
    final night = finishedNight(late: const Duration(minutes: 30), slips: 1);
    await container.finish(night);
    expect(
      await tell(night),
      const MorningStory('The kettle says hello.', isByAi: true),
    );
    expect(server.requests.single.toJson(), {
      'grade': 'wonderful',
      'minutesAsleep': 450,
      'minutesPlanned': 480,
      'minutesLate': 30,
      'slips': 1,
      'streak': 1,
    });
  });

  test('keeps the story, also after a restart', () async {
    final night = finishedNight();
    await container.finish(night);
    final story = await tell(night);
    server.story = 'Another one.';
    container.invalidate(morningStoryProvider);
    expect(await tell(night), story);
    expect(server.requests, hasLength(1));
    expect(kept(), hasLength(1));
  });

  test(
    'tells one from the book if the server has none, and keeps it',
    () async {
      server.story = null;
      final night = finishedNight();
      await container.finish(night);
      final story = await tell(night);
      expect(story.isByAi, isFalse);
      expect(await bookTexts(), contains(story.text));

      server.story = 'Too late.';
      container.invalidate(morningStoryProvider);
      expect(await tell(night), story);
    },
  );

  test('sends nothing before the user has agreed', () async {
    await start(preferences: const {});
    final night = finishedNight();
    await container.finish(night);
    expect((await tell(night)).isByAi, isFalse);
    expect(server.requests, isEmpty);
  });

  test('sends nothing if it is turned off while connecting', () async {
    final connection = Completer<FakeStoryServer>();
    container = await arrivalsContainer(
      now: () => now,
      preferences: const {'morning.ai_stories': true},
      overrides: [storyServerProvider.overrideWith((_) => connection.future)],
    );
    final night = finishedNight();
    await container.finish(night);
    final story = tell(night);
    await pumpEventQueue();
    await container.read(aiStoriesProvider.notifier).set(false);
    connection.complete(server);
    expect((await story).isByAi, isFalse);
    expect(server.requests, isEmpty);
  });

  test('sends nothing if the user turned it off', () async {
    await container.read(aiStoriesProvider.notifier).set(false);
    final night = finishedNight();
    await container.finish(night);
    expect((await tell(night)).isByAi, isFalse);
    expect(server.requests, isEmpty);
  });

  test(
    'sends nothing about old nights and does not keep their story',
    () async {
      final first = finishedNight();
      final second = finishedNight(plan: plannedNight(1));
      await container.finish(first);
      await container.finish(second);
      now = morningOf(1);
      final story = await tell(first);
      expect(story.isByAi, isFalse);
      expect(kept(), isEmpty);
      container.invalidate(morningStoryProvider);
      expect(await tell(first), story);

      now = morningOf(1).add(const Duration(days: 2));
      expect((await tell(second)).isByAi, isFalse);
      expect(server.requests, isEmpty);
    },
  );

  test('keeps two weeks, and repeats none of them', () async {
    server.story = null;
    final told = <String>{};
    // As many wonderful stories as there are for nights without monsters.
    for (var day = 0; day < 16; day++) {
      now = morningOf(day);
      final night = finishedNight(plan: plannedNight(day));
      await container.finish(night);
      final story = (await tell(night)).text;
      if (day < 9) expect(told.add(story), isTrue, reason: 'day $day');
    }
    expect(kept(), hasLength(14));
    expect(kept().last, contains(finishedNight(plan: plannedNight(15)).id));
  });

  test('asks once, even if the user leaves and comes back', () async {
    server.gate = Completer();
    final night = finishedNight();
    await container.finish(night);
    final first = container.listen(morningStoryProvider(night.id), (_, _) {});
    await pumpEventQueue();
    first.close();
    await pumpEventQueue();
    final second = tell(night);
    server.gate!.complete();
    expect((await second).isByAi, isTrue);
    expect(server.requests, hasLength(1));
  });

  test('tells one from the book if the server cannot even be opened', () async {
    final errors = <FlutterErrorDetails>[];
    final report = FlutterError.onError;
    FlutterError.onError = errors.add;
    addTearDown(() => FlutterError.onError = report);
    container = await arrivalsContainer(
      now: () => now,
      preferences: const {'morning.ai_stories': true},
      overrides: [
        storyServerProvider.overrideWith((_) => throw StateError('broken')),
      ],
    );
    final night = finishedNight();
    await container.finish(night);
    expect((await tell(night)).isByAi, isFalse);
    expect(errors, isNotEmpty);
  });

  test('does not need a server', () async {
    container = await arrivalsContainer(now: () => now);
    final night = finishedNight();
    await container.finish(night);
    expect((await tell(night)).isByAi, isFalse);
  });

  test('stats stay within what the server accepts', () async {
    final plan = plannedNight();
    var night = Night.open(id: 'long', plan: plan, at: plan.bedtime);
    for (var i = 0; i < 1100; i++) {
      night = night.withEvent(
        BlockedAppOpened(plan.bedtime.add(Duration(minutes: 2 * i))),
      );
    }
    now = plan.wakeTime.add(const Duration(days: 3));
    await container.finish(night.close(now));
    final record = (await container
        .read(nightRepositoryProvider)
        .load('long'))!;
    final stats = SleepStats.of(record, streak: 1000000);
    expect(stats.grade, NightGrade.haunted);
    expect(stats.slips, 1000);
    expect(stats.streak, 100000);
    expect(stats.minutesAsleep, inInclusiveRange(0, 1440));
  });
}
