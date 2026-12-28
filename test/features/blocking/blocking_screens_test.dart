import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ni_blocking/ni_blocking.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/blocking/blocking.dart';

import '../../support/app_harness.dart';
import 'support.dart';

void main() {
  late DateTime now;
  setUp(() => now = bedtime);

  Future<void> expectGolden(String name) => expectLater(
    find.byType(WidgetsApp),
    matchesGoldenFile('goldens/$name.png'),
  );

  Future<ProviderContainer> open(
    WidgetTester tester,
    String location, {
    List<String> chosen = const [reels],
    Future<void> Function(ProviderContainer container)? prepare,
  }) async {
    final container = await createBlockingContainer(
      now: () => now,
      chosen: chosen,
    );
    await prepare?.call(container);
    await container.read(nightBlockingProvider.notifier).sync();
    await pumpApp(tester, container, location: location);
    await tester.pumpAndSettle();
    return container;
  }

  Finder rowOf(String title) => find.ancestor(
    of: find.text(title),
    matching: find.byType(PixelSwitchRow),
  );
  bool isOn(WidgetTester tester, String title) =>
      tester.widget<PixelSwitchRow>(rowOf(title)).value;

  group('overview', () {
    testWidgets('during the day', (tester) async {
      await open(tester, '/blocking');
      expect(find.text('1 app'), findsOneWidget);
      expect(find.text('Emergency unlock'), findsNothing);
      await expectGolden('blocking_day');
    });

    testWidgets('unlocks in an emergency after one question', (tester) async {
      final container = await open(
        tester,
        '/blocking',
        prepare: (container) => container.openInn(),
      );
      await expectGolden('blocking_night');

      await tester.tap(find.text('Emergency unlock'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Keep them closed'));
      await tester.pumpAndSettle();
      expect(container.read(nightBlockingProvider), NightBlocking.on);

      await tester.tap(find.text('Emergency unlock'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Unlock now'));
      await tester.pumpAndSettle();
      expect(container.read(nightBlockingProvider), NightBlocking.unlocked);
      expect(find.text('Emergency unlock'), findsNothing);
      expect(find.textContaining('You unlocked your apps'), findsOneWidget);
    });

    testWidgets('says so when unlocking fails', (tester) async {
      final phone = BrokenAppBlocker(now: () => now);
      final container = await createFailingContainer(phone: phone);
      await container.openInn();
      await container.read(nightBlockingProvider.notifier).sync();
      await pumpApp(tester, container, location: '/blocking');
      await tester.pumpAndSettle();

      final errors = collectErrors();
      phone.broken.addAll(['emergencyUnlock', 'stop']);
      await tester.tap(find.text('Emergency unlock'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Unlock now'));
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('That did not work'), findsOneWidget);
      expect(errors, isNotEmpty);
      expect(find.text('Emergency unlock'), findsOneWidget);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('asks for what is missing, then blocks', (tester) async {
      final container = await open(
        tester,
        '/blocking',
        prepare: (container) async {
          container.phone.granted.clear();
          await container.openInn();
        },
      );
      expect(find.textContaining('missing a permission'), findsOneWidget);
      await expectGolden('blocking_permissions');

      for (final name in ['Usage access', 'Show over other apps']) {
        await tester.ensureVisible(find.text(name));
        await tester.tap(find.text(name));
        await tester.pumpAndSettle();
        expect(find.text(name), findsNothing);
      }
      expect(container.read(nightBlockingProvider), NightBlocking.on);
      expect(find.text('Notifications (optional)'), findsOneWidget);
    });

    testWidgets('asks for nothing before an app is chosen', (tester) async {
      await open(
        tester,
        '/blocking',
        chosen: [],
        prepare: (container) async => container.phone.granted.clear(),
      );
      expect(find.text('None yet'), findsOneWidget);
      expect(find.text('Usage access'), findsNothing);
    });

    testWidgets('uses the list of the phone where there is one', (
      tester,
    ) async {
      final container = await open(
        tester,
        '/blocking',
        prepare: (container) async => container.phone.hasSystemPicker = true,
      );
      await tester.tap(find.text('Apps to block'));
      await tester.pumpAndSettle();
      expect(container.read(chosenAppsProvider), [reels]);

      container.phone.picks = {reels, chirps};
      await tester.tap(find.text('Apps to block'));
      await tester.pumpAndSettle();
      expect(container.read(chosenAppsProvider), [reels, chirps]);
    });
  });

  group('app picker', () {
    testWidgets('shows the chosen apps first', (tester) async {
      await open(tester, '/blocking/apps');
      expect(isOn(tester, 'Endless Reels'), isTrue);
      expect(isOn(tester, 'Chirps'), isFalse);
      expect(
        tester.getTopLeft(find.text('Endless Reels')).dy,
        lessThan(tester.getTopLeft(find.text('Chirps')).dy),
      );
      await expectGolden('app_picker');
    });

    testWidgets('forgets apps that are gone', (tester) async {
      final container = await open(
        tester,
        '/blocking',
        chosen: [reels, 'com.gone'],
      );
      expect(find.text('1 app'), findsOneWidget);
      await tester.tap(find.text('Apps to block'));
      await tester.pumpAndSettle();
      expect(container.read(chosenAppsProvider), [reels, 'com.gone']);
      await tester.tap(find.text('Chirps'));
      await tester.pumpAndSettle();
      expect(container.read(chosenAppsProvider), [reels, chirps]);
    });

    testWidgets('saves every tap, also quick ones', (tester) async {
      final container = await open(tester, '/blocking/apps', chosen: []);
      await tester.tap(find.text('Endless Reels'));
      await tester.tap(find.text('Chirps'));
      await tester.pumpAndSettle();
      expect(container.read(chosenAppsProvider), [reels, chirps]);

      await tester.tap(find.text('Endless Reels'));
      await tester.pumpAndSettle();
      expect(container.read(chosenAppsProvider), [chirps]);
    });

    testWidgets('finds an app by a part of its name', (tester) async {
      await open(tester, '/blocking/apps');
      await tester.enterText(find.byType(EditableText), ' REEL ');
      await tester.pump();
      expect(find.text('Endless Reels'), findsOneWidget);
      expect(find.text('Chirps'), findsNothing);

      await tester.enterText(find.byType(EditableText), 'bats');
      await tester.pump();
      expect(find.text('No app is called "bats".'), findsOneWidget);
    });

    testWidgets('starts tonight if nothing was blocked yet', (tester) async {
      final container = await open(
        tester,
        '/blocking',
        chosen: [],
        prepare: (container) => container.openInn(),
      );
      await tester.tap(find.text('Apps to block'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chirps'));
      await tester.pumpAndSettle();
      expect(container.phone.openApp(chirps), isFalse);

      await tester.tap(find.bySemanticsLabel('Back'));
      await tester.pumpAndSettle();
      expect(container.phone.openApp(chirps), isTrue);
    });

    testWidgets('says that a change has to wait at night', (tester) async {
      await open(
        tester,
        '/blocking/apps',
        prepare: (container) => container.openInn(),
      );
      expect(
        find.text('The inn is open. Changes count from the next night.'),
        findsOneWidget,
      );
    });

    testWidgets('offers to try again when loading fails', (tester) async {
      final phone = BrokenAppBlocker(now: () => now)
        ..broken.add('blockableApps');
      final errors = collectErrors();
      await pumpApp(
        tester,
        await createFailingContainer(phone: phone),
        location: '/blocking/apps',
      );
      await tester.pumpAndSettle();
      expect(errors, hasLength(1));
      expect(find.textContaining('could not be loaded'), findsOneWidget);

      phone.broken.clear();
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(find.text('Chirps'), findsOneWidget);
    });

    testWidgets('goes back to the old choice if saving fails', (tester) async {
      final phone = BrokenAppBlocker(now: () => now);
      final container = await createFailingContainer(
        phone: phone,
        storage: FullStorage(),
      );
      await pumpApp(tester, container, location: '/blocking/apps');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Chirps'));
      await tester.pump();
      await tester.pump();
      expect(find.text('Your choice could not be saved.'), findsOneWidget);
      expect(isOn(tester, 'Chirps'), isFalse);
      await tester.pump(const Duration(seconds: 5));
    });
  });

  group('night log', () {
    Future<void> badNight(ProviderContainer container) async {
      await container.openInn();
      await container.read(nightBlockingProvider.notifier).sync();
      now = bedtime.add(const Duration(minutes: 45));
      container.phone.openApp(reels);
      now = bedtime.add(const Duration(hours: 2, minutes: 5));
      container.phone.interrupt();
      now = bedtime.add(const Duration(hours: 3));
      await container.phone.emergencyUnlock();
    }

    testWidgets('lists what happened, in local time', (tester) async {
      await open(tester, '/blocking/attempts', prepare: badNight);
      expect(find.text('Monday, 28 December'), findsOneWidget);
      expect(find.text('Endless Reels'), findsOneWidget);
      expect(find.text('11:15 PM'), findsOneWidget);
      expect(find.text('12:35 AM'), findsOneWidget);
      await expectGolden('night_log');
    });

    testWidgets('deletes the log but not the slips', (tester) async {
      final container = await open(
        tester,
        '/blocking/attempts',
        prepare: badNight,
      );
      await tester.tap(find.text('Delete the log'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();

      expect(find.text('Nothing here. The nights were quiet.'), findsOneWidget);
      expect(await container.phone.events('night-1'), isEmpty);
      expect((await container.savedNight()).slips, 1);
      expect(container.read(nightBlockingProvider), NightBlocking.unlocked);
    });

    testWidgets('shows and deletes what happens meanwhile', (tester) async {
      final container = await open(
        tester,
        '/blocking/attempts',
        prepare: (container) => container.openInn(),
      );
      expect(find.text('Endless Reels'), findsNothing);
      container.phone.openApp(reels);
      await tester.pumpAndSettle();
      expect(find.text('Endless Reels'), findsOneWidget);

      await tester.tap(find.text('Delete the log'));
      await tester.pumpAndSettle();
      container.phone.openApp(reels);
      await tester.tap(find.text('Delete'));
      await tester.pumpAndSettle();
      expect(await container.phone.events('night-1'), isEmpty);
    });

    testWidgets('says so when something is left', (tester) async {
      final phone = BrokenAppBlocker(now: () => now);
      final container = await createFailingContainer(phone: phone);
      await container.openInn();
      await container.read(nightBlockingProvider.notifier).sync();
      phone.openApp(reels);
      await pumpApp(tester, container, location: '/blocking/attempts');
      await tester.pumpAndSettle();

      final errors = collectErrors();
      phone.broken.add('events');
      await tester.tap(find.text('Delete the log'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Delete'));
      await tester.pump();
      await tester.pump();
      expect(find.textContaining('Not everything'), findsOneWidget);
      expect(errors, isNotEmpty);
      await tester.pump(const Duration(seconds: 5));
    });

    testWidgets('leaves out nights older than 30 days', (tester) async {
      await open(
        tester,
        '/blocking/attempts',
        prepare: (container) async {
          await badNight(container);
          now = bedtime.add(const Duration(days: 31));
        },
      );
      expect(find.text('Endless Reels'), findsNothing);
    });

    testWidgets('keeps an attempt whose app is gone', (tester) async {
      await open(
        tester,
        '/blocking/attempts',
        prepare: (container) async {
          await badNight(container);
          container.phone.apps.removeWhere((app) => app.id == reels);
        },
      );
      expect(find.text('An app that is gone'), findsOneWidget);
    });
  });

  for (final location in [
    '/blocking',
    '/blocking/apps',
    '/blocking/attempts',
  ]) {
    testWidgets('$location fits a small phone with large text', (tester) async {
      final container = await createBlockingContainer(now: () => now);
      container.phone.granted.remove(BlockingPermission.notifications);
      await container.openInn();
      await container.read(nightBlockingProvider.notifier).sync();
      container.phone.openApp(reels);
      await pumpApp(
        tester,
        container,
        location: location,
        size: const Size(320, 480),
        textScale: 2,
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  }
}
