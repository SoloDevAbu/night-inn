import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/night/night_result.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/quest/quest.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/quests/quests.dart';

import '../../data/telemetry/fake_telemetry_service.dart';
import '../../domain/support.dart';
import '../../support/app_harness.dart';
import 'support.dart';

/// Lets queries answer and shows what follows from them.
Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump();
  }
}

/// Starts the keeper, like the app does.
Future<void> _show(
  WidgetTester tester,
  ProviderContainer container, {
  String location = questsLocation,
  Size size = const Size(360, 780),
  double textScale = 1,
}) async {
  container.listen(questKeeperProvider, (_, _) {});
  await pumpApp(
    tester,
    container,
    location: location,
    size: size,
    textScale: textScale,
  );
  await _settle(tester);
}

/// Gives a quest that the content file has, so that its text shows.
Future<void> _give(
  ProviderContainer container,
  String idea,
  QuestKind kind, {
  int day = 1,
  int target = 1,
  int reward = 6,
  int progress = 0,
}) => container.read(questRepositoryProvider).addAll([
  DailyQuest(
    id: '${plannedNight(day).date}-$idea',
    date: plannedNight(day).date,
    kind: kind,
    target: target,
    reward: reward,
    progress: progress,
  ),
]);

/// Two quests for the day and one for the night.
Future<void> _giveThree(ProviderContainer container) async {
  await _give(container, 'hammer_time', QuestKind.repairDamage, progress: 1);
  await _give(
    container,
    'three_tall_tales',
    QuestKind.readGuestStory,
    target: 3,
    progress: 1,
  );
  await _give(
    container,
    'long_dream',
    QuestKind.sleepMinutes,
    target: 430,
    reward: 12,
  );
}

void main() {
  late TestClock clock;
  setUp(() => clock = TestClock(noon()));

  testWidgets('asks for a bedtime first', (tester) async {
    final container = await questContainer(clock, hasBedtime: false);
    await _show(tester, container);
    await tester.tap(find.text('Choose bedtimes'));
    await _settle(tester);
    expect(find.byKey(const Key('bedtimes')), findsOneWidget);
  });

  testWidgets('shows what to do today and tonight', (tester) async {
    final container = await questContainer(clock);
    await _give(
      container,
      'lamp_on_time',
      QuestKind.openInnOnTime,
      day: 0,
      progress: 1,
      reward: 12,
    );
    await _giveThree(container);
    await _show(tester, container, size: const Size(360, 1500));
    expect(find.text('Waiting for you'), findsOneWidget);
    expect(find.text('Collect 12 coins'), findsOneWidget);
    expect(find.text('Collect 6 coins'), findsOneWidget);
    expect(find.text('1 of 3'), findsOneWidget);
    expect(find.text('Sleep for 7 h 10 min'), findsOneWidget);
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/quests.png'),
    );
  });

  testWidgets('pays the reward once, and counts it', (tester) async {
    final analytics = FakeTelemetryService<AnalyticsEvent>();
    final container = await questContainer(clock, analytics: analytics);
    await _giveThree(container);
    await _show(tester, container);
    final button = find.text('Collect 6 coins');
    await tester.tap(button);
    await tester.tap(button);
    await _settle(tester);
    expect(find.text('6 coins for you. Well done!'), findsOneWidget);
    expect(find.text('Done, and paid.'), findsOneWidget);
    expect(await container.coins(), 6);
    expect(
      analytics.sent.where((event) => event.name == 'quest_finished'),
      hasLength(1),
    );
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('rests from bedtime until the morning', (tester) async {
    final container = await questContainer(clock);
    await _giveThree(container);
    clock.now = plannedNight(1).bedtime.subtract(const Duration(minutes: 5));
    await _show(tester, container);
    expect(find.text('Collect 6 coins'), findsOneWidget);

    // The screen stays open.
    clock.now = plannedNight(1).bedtime;
    await tester.pump(const Duration(minutes: 5));
    await _settle(tester);
    expect(find.textContaining('The list is asleep'), findsOneWidget);
    expect(find.textContaining('Collect'), findsNothing);
    expect(find.text('Hammer and tea'), findsNothing);
    expect(find.text('The long dream'), findsOneWidget);
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/quests_at_night.png'),
    );

    clock.now = plannedNight(1).wakeTime;
    await tester.pump(plannedNight(1).length);
    await _settle(tester);
    expect(find.text('Waiting for you'), findsOneWidget);
    expect(find.text('Collect 6 coins'), findsOneWidget);
  });

  testWidgets('sees which page of the guest book is open', (tester) async {
    final container = await questContainer(clock);
    await container.meet(['common-1', 'common-2']);
    await container.give(QuestKind.readGuestStory, target: 2);
    await _show(tester, container, location: '/');
    final router = container.read(routerProvider);
    for (final (index, id) in ['common-1', 'common-2'].indexed) {
      router.push<void>('/guests/$id').ignore();
      await _settle(tester);
      router.pop();
      await _settle(tester);
      final quest = await container.questOf(1, QuestKind.readGuestStory);
      expect(quest.progress, index + 1);
    }
  });

  testWidgets('sees a decoration that is placed', (tester) async {
    final container = await questContainer(clock);
    final decorations = container.read(decorationRepositoryProvider);
    const piece = OwnedDecoration(id: 'a', decorationId: 'rug');
    await decorations.save(piece);
    await container.give(QuestKind.placeDecoration);
    await _show(tester, container, location: '/');
    await decorations.save(
      piece.placeAt(const Placement(area: AreaId.lobby, x: 1, y: 1)),
    );
    await _settle(tester);
    expect(
      (await container.questOf(1, QuestKind.placeDecoration)).isComplete,
      isTrue,
    );
  });

  testWidgets('leads to where a quest is done', (tester) async {
    final container = await questContainer(clock);
    await _giveThree(container);
    await _show(tester, container, size: const Size(360, 1500));
    await tester.tap(find.text('To the guest book'));
    await _settle(tester);
    expect(find.byKey(const Key('guests')), findsOneWidget);
  });

  testWidgets('says so if the quests cannot be read', (tester) async {
    var isBroken = true;
    final container = await questContainer(
      clock,
      book: () =>
          isBroken ? throw const FormatException('broken') : readQuestBook(),
    );
    await _show(tester, container);
    // The app reports it for the content file and for the quests.
    expect(tester.takeException(), contains('Multiple exceptions (2)'));
    expect(find.textContaining('stuck in the drawer'), findsOneWidget);

    isBroken = false;
    await tester.tap(find.text('Try again'));
    await _settle(tester);
    expect(find.textContaining('stuck in the drawer'), findsNothing);
    expect(find.text('For tonight'), findsOneWidget);
  });

  testWidgets('still shows a quest whose text is gone', (tester) async {
    final container = await questContainer(clock);
    await container.give(QuestKind.repairDamage);
    await _show(tester, container);
    expect(find.text('A small favor'), findsOneWidget);
    expect(find.text('Repair a room of your own inn'), findsOneWidget);
  });

  group('the morning', () {
    Future<void> showMorning(
      WidgetTester tester,
      ProviderContainer container,
      NightRecord record,
    ) async {
      container.listen(questKeeperProvider, (_, _) {});
      tester.view.devicePixelRatio = 2;
      tester.view.physicalSize = const Size(720, 1560);
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: WidgetsApp(
            color: const Color(0xFF000000),
            builder: (_, _) =>
                Overlay.wrap(child: Align(child: questsMorningPart(record))),
          ),
        ),
      );
      await _settle(tester);
    }

    testWidgets('hands out the reward for the night', (tester) async {
      final container = await questContainer(clock);
      await _give(container, 'lamp_on_time', QuestKind.openInnOnTime);
      final night = finishedNight(plan: plannedNight(1));
      await container.settle(night);
      clock.now = plannedNight(1).wakeTime;
      final record = await container
          .read(nightRepositoryProvider)
          .load(night.id);
      await showMorning(tester, container, record!);
      expect(find.text('Quest done'), findsOneWidget);
      await tester.tap(find.text('Collect 6 coins'));
      await _settle(tester);
      expect(find.text('Done, and paid.'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('does not mention a quest that did not work out', (
      tester,
    ) async {
      final container = await questContainer(clock);
      await _give(container, 'lamp_on_time', QuestKind.openInnOnTime);
      final night = finishedNight(
        plan: plannedNight(1),
        late: const Duration(hours: 3),
      );
      await container.settle(night);
      clock.now = plannedNight(1).wakeTime;
      final record = await container
          .read(nightRepositoryProvider)
          .load(night.id);
      await showMorning(tester, container, record!);
      expect(find.byType(PixelPanel), findsNothing);
    });
  });

  testWidgets('fits a small phone with text at twice the size', (tester) async {
    final container = await questContainer(clock);
    await _giveThree(container);
    await _show(tester, container, size: const Size(320, 480), textScale: 2);
    for (var i = 0; i < 12; i++) {
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pump();
    }
  });
}
