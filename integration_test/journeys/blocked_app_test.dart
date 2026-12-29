import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/domain/time/wall_time.dart';
import 'package:night_inn/features/attacks/attacks.dart';
import 'package:night_inn/features/blocking/blocking.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/sleep/sleep.dart';

import 'device.dart';
import 'journey.dart';

/// Someone who scrolls at night, with every permission given: the app that they
/// chose stays closed, a monster comes for the try, and the emergency unlock
/// opens the app again. Everything is real, the block screen and the clock too.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a blocked app brings a monster, until it is unlocked', (
    tester,
  ) async {
    await Device.allowInSettings([
      'GET_USAGE_STATS',
      'SYSTEM_ALERT_WINDOW',
      'SCHEDULE_EXACT_ALARM',
    ]);
    await Device.allow(['android.permission.POST_NOTIFICATIONS']);
    final journey = await Journey.start(tester);
    final container = journey.container;

    await journey.tap(find.text(blockingHomeAction.label));
    await journey.tap(find.text('Apps to block'));
    final apps = await container.read(appBlockerProvider).blockableApps();
    final app = apps.first;
    await journey.tap(find.byKey(ValueKey(app.id)));
    expect(container.read(chosenAppsProvider), [app.id]);
    await journey.goTo('/');

    // Bedtime was ten minutes ago, whatever time it is here.
    final now = DateTime.now();
    WallTime wall(DateTime time) => WallTime(time.hour, time.minute);
    await container
        .read(scheduleRepositoryProvider)
        .save(
          SleepSchedule.everyDay(
            SleepPlan(
              bedtime: wall(now.subtract(const Duration(minutes: 10))),
              wakeTime: wall(now.add(const Duration(hours: 8))),
            ),
          ),
        );
    await journey.tap(find.text(nightHomeAction.label));
    await journey.openInn();
    await journey.until(
      'the app is blocked',
      () => container.read(nightBlockingProvider) == NightBlocking.on,
    );

    await Device.open(app.id);
    await Device.tap('Back to bed');
    await Device.expectGone('Back to bed');
    await Device.open(Device.app);
    await journey.untilInFront();
    await journey.see(
      find.descendant(
        of: find.byType(MonsterNotice),
        matching: find.byType(PixelSprite),
      ),
      patience: Night.unlockGrace + const Duration(seconds: 20),
    );
    final inn = await container.read(innRepositoryProvider).load();
    expect(inn!.areas.values.any((area) => area.damage > 0), isTrue);

    await Device.open(app.id);
    await Device.tap('Emergency unlock');
    // Long enough for the block screen to come back, if it would.
    await Future<void>.delayed(const Duration(seconds: 3));
    await Device.expectInFront(app.id);
    await Device.open(Device.app);
    await journey.untilInFront();
    await journey.until(
      'the unlock is known',
      () => container.read(nightBlockingProvider) == NightBlocking.unlocked,
    );
    await journey.goTo(blockingHomeAction.location);
    await journey.see(
      find.text(
        'You unlocked your apps. They stay open for the rest of this night.',
      ),
    );

    final night = await container.read(nightRepositoryProvider).loadOpen();
    expect(night!.slips, 1);
    expect(night.events.whereType<EmergencyUnlocked>(), hasLength(1));
    await journey.end();
  });
}
