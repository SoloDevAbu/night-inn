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
import 'package:night_inn/features/arrivals/arrivals.dart';
import 'package:night_inn/features/guests/guests.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/sleep/sleep.dart';

/// The core of the game with the real plugins, art, content and database file:
/// open the inn at night, sleep, and meet a new guest in the morning. The app
/// is killed and started again during the night and in the morning.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a good night brings a new guest', (tester) async {
    // Tomorrow, so that the phone's own alarms and timers lie ahead.
    final today = DateTime.now();
    var now = DateTime(today.year, today.month, today.day + 1, 22, 55);
    final folder = await Directory.systemTemp.createTemp('night_to_guest');
    addTearDown(() => folder.delete(recursive: true));

    // The welcome has a test of its own.
    await (await SettingsStore.open()).write('onboarding.done', true);
    ProviderContainer? running;
    Future<ProviderContainer> start() async {
      if (running case final old?) {
        await tester.pumpWidget(const SizedBox());
        final database = old.read(databaseProvider);
        old.dispose();
        await database.close();
      }
      final container = createAppContainer([
        appFoldersProvider.overrideWithValue(AppFolders(folder)),
        settingsStoreProvider.overrideWithValue(await SettingsStore.open()),
        clockProvider.overrideWithValue(() => now.toUtc()),
      ]);
      running = container;
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const NightInnApp(),
        ),
      );
      return container;
    }

    Future<void> waitFor(Finder finder) async {
      for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        // Rows further down do not exist until they are scrolled to.
        final list = find.byType(ListView).hitTestable();
        if (i > 10 && finder.evaluate().isEmpty && list.evaluate().isNotEmpty) {
          await tester.drag(list.last, const Offset(0, -100));
        }
      }
      expect(finder, findsWidgets);
    }

    Future<void> tap(Finder finder) async {
      await waitFor(finder);
      await tester.ensureVisible(finder.last);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tap(finder.last);
      await tester.pump(const Duration(milliseconds: 500));
    }

    await start();
    await waitFor(find.byType(HomeScreen));
    await tap(find.text(nightHomeAction.label));
    // The usual bedtime, 23:00 to 07:00.
    await tap(find.text('Save'));
    await waitFor(find.text('Tonight'));
    await tap(find.text('Open the Inn'));
    // What it asks depends on the version of Android. A no is always fine.
    for (var i = 0; i < 100; i++) {
      await tester.pump(const Duration(milliseconds: 100));
      if (find.text('Close the inn').evaluate().isNotEmpty) break;
      final no = find.text('Not now').hitTestable();
      if (no.evaluate().isNotEmpty) await tester.tap(no);
    }
    await waitFor(find.text('Close the inn'));

    now = DateTime(now.year, now.month, now.day + 1, 6, 58);
    var container = await start();
    final before = await container.read(guestBookRepositoryProvider).load();
    expect(before.entries, isEmpty);
    await tap(find.text("I'm awake"));

    await waitFor(find.byType(MorningArrivals));
    await waitFor(find.textContaining('first visit'));
    final book = await container.read(guestBookRepositoryProvider).load();
    expect(book.entries, isNotEmpty);
    final catalog = await container.read(guestCatalogProvider.future);
    final guest = catalog[book.entries.keys.first]!.guest;
    final wallet = await container.read(walletRepositoryProvider).load();
    expect(wallet.coins, isPositive);
    await waitFor(find.text('${wallet.coins} coins'));

    await tap(find.text(guest.name));
    await waitFor(find.text(guest.story));

    // The night is paid already, and the guest is still there.
    container = await start();
    await waitFor(find.byType(HomeScreen));
    await container.read(nightSettlerProvider.notifier).settle();
    expect(await container.read(guestBookRepositoryProvider).load(), book);
    expect(await container.read(walletRepositoryProvider).load(), wallet);
    await tap(find.text(guestsHomeAction.label));
    await waitFor(
      find.text(
        '${book.entries.length} of '
        '${catalog.profiles.length} guests met',
      ),
    );
    expect(tester.takeException(), isNull);

    await tester.pumpWidget(const SizedBox());
    final database = container.read(databaseProvider);
    container.dispose();
    await database.close();
  });
}
