import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:night_inn/app/night_inn_app.dart';
import 'package:night_inn/app/start.dart';
import 'package:night_inn/data/app_folders.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/balance/balance.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/features/attacks/attacks.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/home/home.dart';

/// A blocked app is opened at night: a monster comes, and the morning leads to
/// the repairs. With the real art, plugins and database file. The opening is
/// written into the night, because blocking needs permissions that only a
/// person can give. ni_blocking has its own test for that part.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a monster comes, and its mess can be repaired', (tester) async {
    // Tomorrow, so that the phone's own alarms and timers lie ahead.
    final today = DateTime.now();
    final bedtime = DateTime(today.year, today.month, today.day + 1, 23);
    final wakeTime = DateTime(today.year, today.month, today.day + 2, 7);
    var now = bedtime.add(const Duration(hours: 1));
    final folder = await Directory.systemTemp.createTemp('monster');
    addTearDown(() => folder.delete(recursive: true));
    // The welcome has a test of its own.
    await (await SettingsStore.open()).write('onboarding.done', true);
    final container = createAppContainer([
      appFoldersProvider.overrideWithValue(AppFolders(folder)),
      settingsStoreProvider.overrideWithValue(await SettingsStore.open()),
      clockProvider.overrideWithValue(() => now.toUtc()),
    ]);
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const NightInnApp(),
      ),
    );

    Future<void> waitFor(Finder finder) async {
      for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(finder, findsWidgets);
    }

    await waitFor(find.byType(HomeScreen));
    final inns = container.read(innRepositoryProvider);
    while (await inns.load() == null) {
      await tester.pump(const Duration(milliseconds: 100));
    }

    final nights = container.read(nightRepositoryProvider);
    await nights.open(
      Night.open(
        id: 'night',
        plan: PlannedNight(
          date: LocalDate(bedtime.year, bedtime.month, bedtime.day),
          bedtime: bedtime.toUtc(),
          wakeTime: wakeTime.toUtc(),
          bedtimeOffset: bedtime.timeZoneOffset,
          wakeOffset: wakeTime.timeZoneOffset,
        ),
        at: bedtime.toUtc(),
      ),
    );
    // Often enough that the staff repair nothing for free after the night.
    for (var i = 0; i < Balance.slipsForRough; i++) {
      final at = bedtime.add(Duration(minutes: 5 * i)).toUtc();
      await nights.change(
        'night',
        (night) => night.withEvent(BlockedAppOpened(at)),
      );
    }
    await waitFor(find.byType(PixelPanel));
    container.read(routerProvider).go('/night');
    await waitFor(
      find.descendant(
        of: find.byType(MonsterNotice),
        matching: find.byType(PixelSprite),
      ),
    );
    var attacks = await nights.loadAttacks('night');
    for (var i = 0; i < 50 && attacks.length < Balance.slipsForRough; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      attacks = await nights.loadAttacks('night');
    }
    expect(attacks, hasLength(Balance.slipsForRough));
    int damageOf(Inn inn) =>
        inn.areas.values.fold(0, (total, area) => total + area.damage);
    final damage = damageOf((await inns.load())!);
    expect(damage, attacks.fold(0, (total, attack) => total + attack.damage));
    expect(damage, isPositive);

    now = wakeTime;
    await nights.change('night', (night) => night.close(now.toUtc()));
    container.read(routerProvider).go('/morning/night');
    await waitFor(find.text('Good morning'));
    await waitFor(find.byType(ListView));
    // Parts further down do not exist until they are scrolled to.
    final repair = find.text('Go and repair');
    for (var i = 0; i < 50 && repair.evaluate().isEmpty; i++) {
      await tester.drag(find.byType(ListView).last, const Offset(0, -100));
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(repair, findsOneWidget);
    await tester.ensureVisible(repair);
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(repair);
    await tester.pump(const Duration(milliseconds: 500));
    expect(container.read(routerProvider).state.uri.path, buildLocation);
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    final database = container.read(databaseProvider);
    container.dispose();
    await database.close();
  });
}
