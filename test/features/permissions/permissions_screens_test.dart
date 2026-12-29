import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ni_alarm/ni_alarm.dart' show AlarmPermission;
import 'package:ni_blocking/ni_blocking.dart';
import 'package:ni_night/ni_night.dart' show MicrophonePermission;
import 'package:ni_night/ni_night_fake.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/domain/time/wall_time.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/permissions/permissions.dart';

import '../../support/app_harness.dart';
import 'support.dart';

/// A phone without a setting for anything.
class _NothingToOpen extends PermissionAsker {
  const new(super.ref);

  @override
  Future<bool> request(InnPermission permission) async => false;
}

/// Like Android, where the question for the microphone also brings the one for
/// notifications.
class _AllowsBoth extends PermissionAsker {
  const new(super.ref);

  @override
  Future<bool> request(InnPermission permission) async {
    (ref.read(nightRecorderProvider) as FakeNightRecorder)
      ..noticeAllowed = true
      ..permission = MicrophonePermission.granted;
    ref.invalidate(permissionNeedsProvider);
    return true;
  }
}

void main() {
  Future<void> show(
    WidgetTester tester,
    ProviderContainer container, {
    String location = '/night',
    double textScale = 1,
    Size size = const Size(360, 780),
  }) async {
    await container
        .read(scheduleRepositoryProvider)
        .save(
          SleepSchedule.everyDay(
            SleepPlan(bedtime: WallTime(23, 0), wakeTime: WallTime(7, 0)),
          ),
        );
    await pumpApp(
      tester,
      container,
      location: location,
      textScale: textScale,
      size: size,
    );
    await settle(tester);
  }

  Future<void> expectImage(String name) => expectLater(
    find.byType(WidgetsApp),
    matchesGoldenFile('goldens/$name.png'),
  );

  group('before the night', () {
    testWidgets('asks one by one, then opens the inn', (tester) async {
      final container = await createPermissionsContainer();
      await show(tester, container);
      expect(find.text('The inn needs your OK'), findsOneWidget);
      await expectImage('tonight_needs_ok');

      await tapText(tester, 'Open the Inn');
      expect(await container.openNight, isNull);
      await expectImage('question');
      for (final title in [
        'Usage access',
        'Show over other apps',
        'Ring on time',
        'Notifications',
      ]) {
        expect(find.text(title), findsOneWidget);
        // On a real phone it is one permission for all features.
        container.blocker.granted.add(BlockingPermission.notifications);
        await tapText(tester, 'Allow');
      }

      expect(find.byType(PermissionQuestion), findsNothing);
      expect(await container.openNight, isNotNull);
      // Nice to have, so they wait on their own screen.
      expect(
        container.alarm.granted,
        isNot(contains(AlarmPermission.fullScreen)),
      );
      expect(
        container.blocker.granted,
        isNot(contains(BlockingPermission.unrestrictedBattery)),
      );
    });

    testWidgets('opens the inn whatever the answers, and asks once', (
      tester,
    ) async {
      final container = await createPermissionsContainer();
      await show(tester, container);
      await tapText(tester, 'Open the Inn');
      for (var i = 0; i < 4; i++) {
        await tapText(tester, 'Not now');
      }
      final night = await container.openNight;
      expect(night, isNotNull);

      await container.read(nightRepositoryProvider).discard(night!.id);
      await settle(tester);
      expect(find.text('The inn needs your OK'), findsOneWidget);
      await tapText(tester, 'Open the Inn');
      expect(find.byType(PermissionQuestion), findsNothing);
      expect(await container.openNight, isNotNull);
    });

    testWidgets('closing a question counts as not now', (tester) async {
      final container = await createPermissionsContainer(alarm: false);
      await show(tester, container);
      await tapText(tester, 'Open the Inn');
      await tester.binding.handlePopRoute();
      await settle(tester);

      expect(find.text('Show over other apps'), findsOneWidget);
      expect(
        container
            .read(permissionMemoryProvider)
            .isDeclined(InnPermission.usageAccess),
        isTrue,
      );
    });

    testWidgets('waits for the user to come back from the settings', (
      tester,
    ) async {
      final container = await createPermissionsContainer(alarm: false);
      container.blocker.grantsWhenAsked = false;
      await show(tester, container);
      await tapText(tester, 'Open the Inn');
      await tapText(tester, 'Allow');
      await leaveAndReturn(tester);
      expect(find.text('Usage access'), findsOneWidget);
      expect(find.textContaining('not allowed yet'), findsOneWidget);

      await tapText(tester, 'Allow');
      container.blocker.granted.add(BlockingPermission.usageAccess);
      await leaveAndReturn(tester);
      expect(find.text('Usage access'), findsNothing);
      expect(find.text('Show over other apps'), findsOneWidget);
    });

    testWidgets('does not ask for what the last answer also allowed', (
      tester,
    ) async {
      final container = await createPermissionsContainer(
        apps: [],
        alarm: false,
        recording: true,
        overrides: [permissionAskerProvider.overrideWith(_AllowsBoth.new)],
      );
      await show(tester, container);
      await tapText(tester, 'Open the Inn');
      expect(find.text('Microphone'), findsOneWidget);
      await tapText(tester, 'Allow');
      expect(find.byType(PermissionQuestion), findsNothing);
      expect(await container.openNight, isNotNull);
    });

    testWidgets('does not ask for what was allowed on the same trip', (
      tester,
    ) async {
      final container = await createPermissionsContainer(alarm: false);
      container.blocker.grantsWhenAsked = false;
      await show(tester, container);
      await tapText(tester, 'Open the Inn');
      await tapText(tester, 'Allow');
      container.blocker.granted.addAll(BlockingPermission.values);
      await leaveAndReturn(tester);
      expect(find.byType(PermissionQuestion), findsNothing);
      expect(
        container
            .read(permissionMemoryProvider)
            .isDeclined(InnPermission.overlay),
        isFalse,
      );
    });

    testWidgets('asks again after a no, a yes elsewhere and a loss', (
      tester,
    ) async {
      final container = await createPermissionsContainer(alarm: false);
      await show(tester, container);
      await container
          .read(permissionMemoryProvider)
          .rememberNo(InnPermission.usageAccess);
      container.blocker.granted.addAll(BlockingPermission.values);
      await leaveAndReturn(tester);
      container.blocker.granted.remove(BlockingPermission.usageAccess);
      await leaveAndReturn(tester);
      await tapText(tester, 'Open the Inn');
      expect(find.text('Usage access'), findsOneWidget);
    });

    testWidgets('a second tap while the phone thinks changes nothing', (
      tester,
    ) async {
      final container = await createPermissionsContainer(
        overrides: [
          permissionNeedsProvider.overrideWith((_) async {
            await Future<void>.delayed(const Duration(seconds: 1));
            return const [
              PermissionNeed(
                permission: InnPermission.usageAccess,
                isAllowed: false,
                requiredBy: {NightHelper.blocking},
              ),
            ];
          }),
        ],
      );
      await show(tester, container);
      final button = find.text('Open the Inn');
      await tester.tap(button);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(button);
      await tester.pump(const Duration(seconds: 1));
      await settle(tester);
      expect(
        find.byType(PermissionQuestion, skipOffstage: false),
        findsOneWidget,
      );
      expect(await container.openNight, isNull);
      await tapText(tester, 'Not now');
      expect(find.byType(PermissionQuestion), findsNothing);
      expect(await container.openNight, isNotNull);
    });

    testWidgets('says what to do on the settings page after a final no', (
      tester,
    ) async {
      final container = await createPermissionsContainer(
        apps: const [],
        alarm: false,
        recording: true,
      );
      container.recorder.permission = MicrophonePermission.deniedForever;
      await show(tester, container);
      await tapText(tester, 'Open the Inn');
      final microphone = find.textContaining(
        'If a settings page opens instead, allow the microphone there under '
        'Permissions.',
      );
      expect(microphone, findsOneWidget);
      await tapText(tester, 'Allow');
      expect(container.recorder.settingsOpened, isTrue);
      await leaveAndReturn(tester);
      expect(microphone, findsOneWidget);
      expect(find.textContaining('not allowed yet'), findsOneWidget);

      await tapText(tester, 'Not now');
      expect(find.text('Notifications'), findsOneWidget);
      expect(
        find.textContaining(
          'If a settings page opens instead, turn on notifications there.',
        ),
        findsOneWidget,
      );
    });

    testWidgets('says so if the phone has no such setting', (tester) async {
      final container = await createPermissionsContainer(
        alarm: false,
        overrides: [permissionAskerProvider.overrideWith(_NothingToOpen.new)],
      );
      await show(tester, container);
      await tapText(tester, 'Open the Inn');
      await tapText(tester, 'Allow');
      expect(find.text('This phone has no setting for that.'), findsOneWidget);
      expect(find.text('Allow'), findsNothing);
      await tapText(tester, 'Go on');
      expect(find.text('Show over other apps'), findsOneWidget);
    });

    testWidgets('opens the inn even if the phone does not answer', (
      tester,
    ) async {
      final container = await createPermissionsContainer(
        overrides: [
          permissionNeedsProvider.overrideWith(
            (_) => throw StateError('no answer'),
          ),
        ],
      );
      await show(tester, container);
      expect(tester.takeException(), isNotNull);
      await tapText(tester, 'Open the Inn');
      expect(find.byType(PermissionQuestion), findsNothing);
      expect(await container.openNight, isNotNull);
    });

    testWidgets('says nothing when all is allowed', (tester) async {
      final container = await createPermissionsContainer(recording: true);
      container.blocker.granted.addAll(BlockingPermission.values);
      container.alarm.granted.addAll(AlarmPermission.values);
      container.recorder
        ..noticeAllowed = true
        ..permission = MicrophonePermission.granted;
      await show(tester, container);
      expect(find.text('The inn needs your OK'), findsNothing);
      await tapText(tester, 'Open the Inn');
      expect(find.byType(PermissionQuestion), findsNothing);
      expect(await container.openNight, isNotNull);
    });
  });

  group('permissions screen', () {
    testWidgets('shows what is allowed and asks for the rest', (tester) async {
      final container = await createPermissionsContainer(recording: true);
      container.blocker.granted.add(BlockingPermission.usageAccess);
      await show(tester, container, location: '/permissions');
      await expectImage('permissions');

      await tapText(tester, 'Usage access');
      expect(find.byType(PermissionQuestion), findsNothing);

      await tapText(tester, 'Stay awake');
      await tapText(tester, 'Allow');
      expect(
        container.blocker.granted,
        contains(BlockingPermission.unrestrictedBattery),
      );
      expect(find.byType(PermissionQuestion), findsNothing);
    });

    testWidgets('is empty when nothing needs anything', (tester) async {
      final container = await createPermissionsContainer(
        apps: [],
        alarm: false,
      );
      await show(tester, container, location: '/permissions');
      expect(find.textContaining('Nothing that you turned on'), findsOneWidget);
    });

    testWidgets('tries again after a failure', (tester) async {
      final container = await createPermissionsContainer(
        overrides: [
          permissionNeedsProvider.overrideWith(
            (_) => throw StateError('no answer'),
          ),
        ],
      );
      await show(tester, container, location: '/permissions');
      expect(tester.takeException(), isNotNull);
      expect(
        find.text('The phone did not say what is allowed.'),
        findsOneWidget,
      );
      await tapText(tester, 'Try again');
      expect(tester.takeException(), isNotNull);
    });

    testWidgets('fits large text on a small phone', (tester) async {
      final container = await createPermissionsContainer(recording: true);
      await show(
        tester,
        container,
        location: '/permissions',
        textScale: 2,
        size: const Size(320, 480),
      );
      await tapText(tester, 'Usage access');
      expect(find.byType(PixelDialog), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
