import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/features/progress/progress.dart';

import '../../domain/support.dart';
import '../../support/app_harness.dart';
import 'support.dart';

DateTime june(int day, int hour) => DateTime.utc(2026, 6, day, hour);

/// A night of 2 June 2026 plus [day] - 1 days with this much sleep.
Night slept(int day, int minutes, {int late = 0, int slips = 0}) =>
    finishedNight(
      plan: plannedNight(day),
      late: Duration(minutes: late),
      asleep: Duration(minutes: minutes),
      slips: slips,
    );

/// Seven weeks that slowly get better, up to Saturday 25 July.
final List<Night> manyNights = [
  for (var day = 0; day < 54; day++)
    if (day % 9 != 4 || day > 40)
      switch (day) {
        49 => slept(day, 470),
        50 => slept(day, 380, late: 60),
        51 => slept(day, 180, late: 150, slips: 8),
        52 => slept(day, 445, late: 20),
        53 => slept(day, 525),
        _ when day % 7 > 1 + day ~/ 10 => slept(day, 330, late: 80, slips: 1),
        _ => slept(day, 430 + day % 5 * 12),
      },
];
final afterManyNights = DateTime.utc(2026, 7, 25, 12);

void main() {
  Future<ProviderContainer> show(
    WidgetTester tester,
    TestClock clock,
    List<Night> nights, {
    Size size = const Size(360, 780),
    double textScale = 1,
  }) async {
    final container = await progressContainer(clock);
    for (final night in nights) {
      await container.settle(night);
    }
    await pumpApp(
      tester,
      container,
      location: progressLocation,
      size: size,
      textScale: textScale,
    );
    await settleScreen(tester);
    return container;
  }

  Future<void> tapLabel(WidgetTester tester, String label) async {
    await tester.tap(find.bySemanticsLabel(label));
    await settleScreen(tester);
  }

  Future<void> comeBack(WidgetTester tester) async {
    [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ].forEach(tester.binding.handleAppLifecycleStateChanged);
    await settleScreen(tester);
  }

  testWidgets('invites a new user to a first night', (tester) async {
    await show(tester, TestClock(june(1, 12)), const []);
    expect(find.text('0 nights'), findsOneWidget);
    expect(find.text('Your first good night starts a streak.'), findsOneWidget);
    expect(find.textContaining('Open the inn tonight'), findsOneWidget);
    expect(find.text('Week by week'), findsNothing);
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/first_day.png'),
    );
  });

  testWidgets('shows the streak, the week and the weeks before', (
    tester,
  ) async {
    await show(
      tester,
      TestClock(afterManyNights),
      manyNights,
      size: const Size(360, 1360),
    );
    expect(find.text('This week'), findsOneWidget);
    expect(find.text('6 h 40 min'), findsOneWidget);
    expect(find.text('Saturday 25 Jul'), findsNothing);
    expect(find.text('Friday 24 Jul'), findsOneWidget);
    expect(find.text('3 h, haunted'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('^Good nights in each week from 1 Jun: ')),
      findsOneWidget,
    );
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/progress.png'),
    );
  });

  testWidgets('goes back week by week, and no further than the first', (
    tester,
  ) async {
    await show(tester, TestClock(june(17, 12)), [
      slept(1, 480),
      slept(8, 420),
      slept(14, 480),
    ], size: const Size(360, 1500));
    expect(find.text('This week'), findsOneWidget);
    expect(find.textContaining('1 h more per night'), findsOneWidget);
    await tapLabel(tester, 'Later week');
    expect(find.text('This week'), findsOneWidget);

    await tapLabel(tester, 'Earlier week');
    expect(find.text('Last week'), findsOneWidget);
    expect(find.text('Tuesday 9 Jun'), findsOneWidget);
    expect(find.textContaining('1 h less per night'), findsOneWidget);

    await tapLabel(tester, 'Earlier week');
    expect(find.text('1 Jun to 7 Jun'), findsOneWidget);
    expect(find.textContaining('per night'), findsNothing);
    await tapLabel(tester, 'Earlier week');
    expect(find.text('1 Jun to 7 Jun'), findsOneWidget);

    await tapLabel(tester, 'Later week');
    expect(find.text('Last week'), findsOneWidget);
  });

  testWidgets('finds the old nights after a break of many weeks', (
    tester,
  ) async {
    await show(tester, TestClock(DateTime.utc(2026, 12, 2, 12)), [
      slept(1, 480),
    ]);
    expect(find.text('No night of this week is over yet.'), findsOneWidget);
    await tapLabel(tester, 'Earlier week');
    expect(find.text('The inn stayed closed that week.'), findsOneWidget);
    for (var i = 0; i < 40; i++) {
      await tapLabel(tester, 'Earlier week');
    }
    expect(find.text('1 Jun to 7 Jun'), findsOneWidget);
  });

  testWidgets('on a Monday, shows the week that just ended', (tester) async {
    final clock = TestClock(june(8, 8));
    await show(tester, clock, [slept(6, 480)]);
    expect(find.text('Last week'), findsOneWidget);

    // The next day, when the app comes back.
    clock.now = june(9, 8);
    await comeBack(tester);
    expect(find.text('This week'), findsOneWidget);
  });

  testWidgets('keeps the last week until the night of Monday is over', (
    tester,
  ) async {
    final clock = TestClock(DateTime.utc(2026, 6, 9, 0, 30));
    final container = await show(tester, clock, [slept(6, 480)]);
    final monday = plannedNight(7);
    await container
        .read(nightRepositoryProvider)
        .open(Night.open(id: 'open', plan: monday, at: monday.bedtime));
    await settleScreen(tester);
    expect(find.text('Last week'), findsOneWidget);
    expect(find.text('Sunday 7 Jun'), findsOneWidget);

    // Still in bed after the wake time.
    clock.now = june(9, 8);
    await comeBack(tester);
    expect(find.text('This week'), findsOneWidget);
    expect(find.text('No night of this week is over yet.'), findsOneWidget);
  });

  testWidgets('moves on to a new week after going back and forth', (
    tester,
  ) async {
    final clock = TestClock(june(5, 12));
    await show(tester, clock, [slept(-5, 480), slept(1, 480)]);
    await tapLabel(tester, 'Earlier week');
    expect(find.text('Last week'), findsOneWidget);
    await tapLabel(tester, 'Later week');
    expect(find.text('This week'), findsOneWidget);

    clock.now = june(12, 12);
    await comeBack(tester);
    expect(find.text('This week'), findsOneWidget);
  });

  testWidgets('a night leads to its morning', (tester) async {
    final container = await show(tester, TestClock(june(3, 12)), [
      slept(1, 480),
    ]);
    await tester.ensureVisible(find.text('Tuesday 2 Jun'));
    await tester.pump();
    await tester.tap(find.text('Tuesday 2 Jun'));
    await settleScreen(tester);
    expect(container.location, '/morning/night-2026-06-02');
  });

  testWidgets('fits a night much longer than eight hours', (tester) async {
    await show(tester, TestClock(june(3, 12)), [slept(1, 13 * 60)]);
    expect(find.text('12h'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('fits a small phone with text at twice the size', (tester) async {
    await show(
      tester,
      TestClock(afterManyNights),
      manyNights,
      size: const Size(320, 480),
      textScale: 2,
    );
    for (var i = 0; i < 12; i++) {
      expect(tester.takeException(), isNull);
      await tester.drag(find.byType(ListView), const Offset(0, -300));
      await tester.pump();
    }
  });

  testWidgets('looks right with large text', (tester) async {
    await show(
      tester,
      TestClock(afterManyNights),
      manyNights,
      size: const Size(360, 2480),
      textScale: 2,
    );
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/progress_large_text.png'),
    );
  });
}
