import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ni_alarm/ni_alarm_fake.dart';
import 'package:ni_blocking/ni_blocking.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/domain/time/wall_time.dart';
import 'package:night_inn/features/blocking/block_screen_content.dart';
import 'package:night_inn/features/blocking/blocking.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/sleep/sleep.dart';

import '../../domain/support.dart';
import '../../support/app_harness.dart';
import 'support.dart';

/// Blocking and the night screen together, with nothing in between replaced.
void main() {
  late DateTime now;
  setUp(() => now = bedtime);

  Future<ProviderContainer> start({bool isBlocking = true}) async {
    final container = await createTestContainer(
      now: () => now,
      preferences: {
        'blocking.apps': [reels],
      },
      overrides: [timeZoneProvider.overrideWithValue(const TestZone(5.5))],
      startup: [if (isBlocking) nightBlockingProvider, nightKeeperProvider],
    );
    await container
        .read(scheduleRepositoryProvider)
        .save(
          SleepSchedule.everyDay(
            SleepPlan(bedtime: WallTime(22, 30), wakeTime: WallTime(7, 0)),
          ),
        );
    return container;
  }

  testWidgets('the night screen has the emergency unlock', (tester) async {
    final container = await start();
    // The clocks of the test's time zone show 7:00 at [wakeTime].
    (container.read(gentleAlarmProvider) as FakeGentleAlarm).toInstant = (_) =>
        wakeTime;
    await container.read(nightKeeperProvider).open();
    await container.read(nightBlockingProvider.notifier).sync();
    await pumpApp(tester, container, location: '/night');
    await tester.pump();
    await tester.ensureVisible(find.text('Emergency unlock'));
    await tester.pump();
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/night_screen.png'),
    );

    await tester.tap(find.text('Emergency unlock'));
    await tester.pump();
    await tester.tap(find.text('Unlock now'));
    for (var i = 0; i < 6; i++) {
      await tester.pump();
    }
    expect(container.phone.openApp(reels), isFalse);
    expect(find.text('Emergency unlock'), findsNothing);
    expect(
      (await container.read(nightRepositoryProvider).loadOpen())?.slips,
      0,
    );
  });

  test('the morning knows of slips from before the app started', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    // As if the app had been killed and blocking has not caught up yet.
    final container = await start(isBlocking: false);
    final keeper = container.read(nightKeeperProvider);
    final night = await keeper.open();
    await container.phone.start(
      BlockingPlan(
        nightId: night.id,
        appIds: const {reels},
        until: wakeTime,
        screen: blockScreenOf(night.plan.date),
        notice: blockingNotice,
      ),
    );
    now = bedtime.add(const Duration(hours: 2));
    container.phone.openApp(reels);
    now = wakeTime;

    await keeper.close(night.id);
    final router = container.read(routerProvider);
    expect(
      router.routeInformationProvider.value.uri.path,
      morningLocation(night.id),
    );
    expect((await container.savedNight(night.id)).slips, 1);
  });
}
