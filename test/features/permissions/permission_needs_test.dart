import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ni_alarm/ni_alarm.dart';
import 'package:ni_blocking/ni_blocking.dart';
import 'package:ni_night/ni_night.dart';
import 'package:night_inn/features/permissions/permissions.dart';
import 'package:night_inn/features/permissions/permissions_strings.dart';

import 'support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<List<PermissionNeed>> needsOf(ProviderContainer container) {
    container.invalidate(permissionNeedsProvider);
    return container.read(permissionNeedsProvider.future);
  }

  Future<List<InnPermission>> missing(ProviderContainer container) async => [
    for (final need in await needsOf(container))
      if (!need.isAllowed) need.permission,
  ];

  test('nothing in use needs nothing', () async {
    final container = await createPermissionsContainer(apps: [], alarm: false);
    expect(await needsOf(container), isEmpty);
  });

  test('blocking brings only its own needs', () async {
    expect(await missing(await createPermissionsContainer(alarm: false)), [
      InnPermission.usageAccess,
      InnPermission.overlay,
      InnPermission.notifications,
      InnPermission.unrestrictedBattery,
    ]);
  });

  test('the alarm brings only its own needs', () async {
    expect(await missing(await createPermissionsContainer(apps: [])), [
      InnPermission.exactAlarms,
      InnPermission.notifications,
      InnPermission.fullScreen,
    ]);
  });

  test('recording brings only its own needs', () async {
    final container = await createPermissionsContainer(
      apps: [],
      alarm: false,
      recording: true,
    );
    expect(await missing(container), [
      InnPermission.microphone,
      InnPermission.notifications,
    ]);
  });

  for (final recording in [false, true]) {
    test('notifications are required if recording is $recording', () async {
      final needs = await needsOf(
        await createPermissionsContainer(recording: recording),
      );
      expect(
        needs
            .singleWhere(
              (need) => need.permission == InnPermission.notifications,
            )
            .requiredBy,
        {if (recording) NightHelper.recording},
      );
    });
  }

  test('notifications count only once every feature can show them', () async {
    final container = await createPermissionsContainer(recording: true);
    final asker = container.read(permissionAskerProvider);
    Future<bool> isMissing() async =>
        (await missing(container)).contains(InnPermission.notifications);

    // The alarm's own channel can be off while the rest is on.
    container.blocker.granted.add(BlockingPermission.notifications);
    container.recorder.noticeAllowed = true;
    expect(await isMissing(), isTrue);

    expect(await asker.request(InnPermission.notifications), isTrue);
    expect(container.alarm.granted, contains(AlarmPermission.notifications));
    expect(await isMissing(), isFalse);

    container.blocker.granted.remove(BlockingPermission.notifications);
    await asker.request(InnPermission.notifications);
    expect(await isMissing(), isFalse);

    container.recorder.noticeAllowed = false;
    await asker.request(InnPermission.notifications);
    expect(await isMissing(), isFalse);
  });

  test('each permission is asked of the right plugin', () async {
    final container = await createPermissionsContainer(recording: true);
    final asker = container.read(permissionAskerProvider);
    for (final permission in InnPermission.values) {
      expect(await missing(container), contains(permission));
      // One feature after the other may have to ask for notifications.
      for (var i = 0; i < 3; i++) {
        await asker.request(permission);
      }
      expect(await missing(container), isNot(contains(permission)));
    }
    expect(await missing(container), isEmpty);
  });

  test('a final no to the microphone leads to the settings', () async {
    final container = await createPermissionsContainer(recording: true);
    container.recorder.permission = MicrophonePermission.deniedForever;
    await container
        .read(permissionAskerProvider)
        .request(InnPermission.microphone);
    expect(container.recorder.settingsOpened, isTrue);
  });

  test('remembers a no until it becomes a yes', () async {
    final container = await createPermissionsContainer();
    final memory = container.read(permissionMemoryProvider);
    await memory.rememberNo(InnPermission.overlay);
    await memory.rememberNo(InnPermission.overlay);
    await memory.rememberNo(InnPermission.usageAccess);
    expect(memory.isDeclined(InnPermission.overlay), isTrue);

    // Allowed in the phone's settings, without any question of ours.
    container.blocker.granted.add(BlockingPermission.overlay);
    await needsOf(container);
    expect(memory.isDeclined(InnPermission.overlay), isFalse);
    expect(memory.isDeclined(InnPermission.usageAccess), isTrue);
  });

  test('says what notifications are for in the features in use', () {
    String reason(Set<NightHelper> usedBy) => PermissionsStrings.reason(
      PermissionNeed(
        permission: InnPermission.notifications,
        isAllowed: false,
        usedBy: usedBy,
      ),
    );
    expect(reason({NightHelper.recording}), contains('nothing is recorded'));
    expect(reason({NightHelper.recording}), isNot(contains('alarm')));
    expect(reason({NightHelper.alarm}), isNot(contains('recorded')));
    expect(reason({NightHelper.blocking}), contains('unlocks your apps'));
  });
}
