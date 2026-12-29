import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ni_alarm/ni_alarm.dart';
import 'package:ni_blocking/ni_blocking.dart';
import 'package:ni_night/ni_night.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/features/alarm/alarm.dart';
import 'package:night_inn/features/blocking/blocking.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/recording/recording.dart';

/// Something that the user can turn on and that needs the phone's permission.
enum NightHelper { blocking, alarm, recording }

/// Everything that the night may need, in the order in which to ask.
///
/// Health Connect is not here, because its own switches ask for it and nothing
/// at night depends on it.
enum InnPermission {
  usageAccess,
  overlay,
  exactAlarms,
  microphone,
  notifications,
  fullScreen,
  unrestrictedBattery,
}

/// A permission that a feature in use asks for.
final class PermissionNeed extends Value {
  const new({
    required this.permission,
    required this.isAllowed,
    this.usedBy = const {},
    this.requiredBy = const {},
  });

  final InnPermission permission;
  final bool isAllowed;

  /// The features in use that ask for it.
  final Set<NightHelper> usedBy;

  /// Those that do nothing without it. The others only work less well.
  final Set<NightHelper> requiredBy;

  /// Whether a feature that the user turned on is held up by this.
  bool get isBlocking => !isAllowed && requiredBy.isNotEmpty;

  @override
  List<Object?> get props => [permission, isAllowed, usedBy, requiredBy];
}

/// What the features in use need. Empty if the user turned none of them on.
///
/// Looked up again whenever the app comes back to the front, because most
/// permissions are given in the phone's settings.
final permissionNeedsProvider = FutureProvider<List<PermissionNeed>>((
  ref,
) async {
  final lifecycle = AppLifecycleListener(onResume: ref.invalidateSelf);
  ref.onDispose(lifecycle.dispose);
  final blocks = ref.watch(
    chosenAppsProvider.select((apps) => apps.isNotEmpty),
  );
  final rings = ref.watch(alarmOnProvider);
  final records = ref.watch(recordingEnabledProvider);
  final blocker = ref.watch(appBlockerProvider);
  final alarm = ref.watch(gentleAlarmProvider);
  final recorder = ref.watch(nightRecorderProvider);
  final memory = ref.watch(permissionMemoryProvider);

  final (blockingLacks, alarmLacks, hasMicrophone, showsNotice) = await (
    blocks
        ? blocker.missingPermissions()
        : Future.syncValue(<BlockingPermission>{}),
    rings ? alarm.missingPermissions() : Future.syncValue(<AlarmPermission>{}),
    records
        ? recorder.microphonePermission().then(
            (answer) => answer == MicrophonePermission.granted,
          )
        : Future.syncValue(true),
    records ? recorder.canShowNotice() : Future.syncValue(true),
  ).wait;

  PermissionNeed blocking(
    InnPermission permission,
    BlockingPermission native, {
    bool isRequired = true,
  }) => PermissionNeed(
    permission: permission,
    isAllowed: !blockingLacks.contains(native),
    usedBy: const {NightHelper.blocking},
    requiredBy: {if (isRequired) NightHelper.blocking},
  );

  final needs = [
    if (blocks) ...[
      blocking(InnPermission.usageAccess, BlockingPermission.usageAccess),
      blocking(InnPermission.overlay, BlockingPermission.overlay),
    ],
    if (rings)
      PermissionNeed(
        permission: InnPermission.exactAlarms,
        isAllowed: !alarmLacks.contains(AlarmPermission.exactAlarms),
        usedBy: const {NightHelper.alarm},
        requiredBy: const {NightHelper.alarm},
      ),
    if (records)
      PermissionNeed(
        permission: InnPermission.microphone,
        isAllowed: hasMicrophone,
        usedBy: const {NightHelper.recording},
        requiredBy: const {NightHelper.recording},
      ),
    if (blocks || rings || records)
      PermissionNeed(
        permission: InnPermission.notifications,
        isAllowed:
            !blockingLacks.contains(BlockingPermission.notifications) &&
            !alarmLacks.contains(AlarmPermission.notifications) &&
            showsNotice,
        usedBy: {
          if (blocks) NightHelper.blocking,
          if (rings) NightHelper.alarm,
          if (records) NightHelper.recording,
        },
        requiredBy: {if (records) NightHelper.recording},
      ),
    if (rings)
      PermissionNeed(
        permission: InnPermission.fullScreen,
        isAllowed: !alarmLacks.contains(AlarmPermission.fullScreen),
        usedBy: const {NightHelper.alarm},
      ),
    if (blocks)
      blocking(
        InnPermission.unrestrictedBattery,
        BlockingPermission.unrestrictedBattery,
        isRequired: false,
      ),
  ];
  // Wherever it was allowed: if it is taken away later, that is a new question.
  await memory.forgetNo({
    for (final need in needs)
      if (need.isAllowed) need.permission,
  });
  return needs;
}, retry: (_, _) => null);

/// Permissions that the user said "Not now" to, so that no night starts with
/// the same question again.
final NotifierProvider<SettingNotifier<List<String>>, List<String>>
_declinedProvider = settingProvider('permissions.declined', const []);

/// Which permissions the user said "Not now" to.
final permissionMemoryProvider = Provider<PermissionMemory>(
  PermissionMemory.new,
);

final class PermissionMemory {
  const new(this._ref);

  final Ref _ref;

  bool isDeclined(InnPermission permission) =>
      _ref.read(_declinedProvider).contains(permission.name);

  /// Remembers the user's no. Never throws: if it cannot be saved, the question
  /// just comes once more.
  Future<void> rememberNo(InnPermission permission) =>
      _save({..._ref.read(_declinedProvider), permission.name});

  /// Forgets an earlier no to those of [allowed]. Never throws.
  Future<void> forgetNo(Set<InnPermission> allowed) => _save(
    _ref.read(_declinedProvider).toSet().difference({
      for (final permission in allowed) permission.name,
    }),
  );

  Future<void> _save(Set<String> declined) async {
    if (declined.length == _ref.read(_declinedProvider).length) return;
    try {
      await _ref.read(_declinedProvider.notifier).set([...declined]);
    } on Object catch (error, stack) {
      reportPermissionFailure(error, stack);
    }
  }
}

/// Asks the phone for permissions, whichever plugin that takes.
final permissionAskerProvider = Provider<PermissionAsker>(PermissionAsker.new);

class PermissionAsker {
  const new(this.ref);

  @protected
  final Ref ref;

  /// Opens the phone's question or setting. Returns false if it has none.
  Future<bool> request(InnPermission permission) async {
    final blocker = ref.read(appBlockerProvider);
    final alarm = ref.read(gentleAlarmProvider);
    final opened = await switch (permission) {
      InnPermission.usageAccess => blocker.requestPermission(
        BlockingPermission.usageAccess,
      ),
      InnPermission.overlay => blocker.requestPermission(
        BlockingPermission.overlay,
      ),
      InnPermission.unrestrictedBattery => blocker.requestPermission(
        BlockingPermission.unrestrictedBattery,
      ),
      InnPermission.exactAlarms => alarm.requestPermission(
        AlarmPermission.exactAlarms,
      ),
      InnPermission.fullScreen => alarm.requestPermission(
        AlarmPermission.fullScreen,
      ),
      InnPermission.microphone => _requestMicrophone(),
      InnPermission.notifications => _requestNotifications(),
    };
    // A question in a dialog does not always send the app to the background,
    // which is when the others look again by themselves.
    await ref.read(nightBlockingProvider.notifier).sync();
    ref.invalidate(permissionNeedsProvider);
    return opened;
  }

  Future<bool> _requestMicrophone() async {
    final answer = await ref.read(nightRecordingProvider.notifier).turnOn();
    if (answer == MicrophonePermission.deniedForever) {
      await ref.read(nightRecorderProvider).openAppSettings();
    }
    return true;
  }

  /// All features share one permission, but the alarm also has a channel of its
  /// own that can be off. So whichever feature lacks it asks.
  Future<bool> _requestNotifications() async {
    final alarm = ref.read(gentleAlarmProvider);
    if (ref.read(alarmOnProvider) &&
        (await alarm.missingPermissions()).contains(
          AlarmPermission.notifications,
        )) {
      return await alarm.requestPermission(AlarmPermission.notifications);
    }
    final blocker = ref.read(appBlockerProvider);
    if (ref.read(chosenAppsProvider).isNotEmpty &&
        (await blocker.missingPermissions()).contains(
          BlockingPermission.notifications,
        )) {
      return await blocker.requestPermission(BlockingPermission.notifications);
    }
    final recorder = ref.read(nightRecorderProvider);
    if (await recorder.requestNotice()) {
      await ref.read(nightRecordingProvider.notifier).startAgain();
    } else {
      await recorder.openAppSettings();
    }
    return true;
  }
}

void reportPermissionFailure(Object error, StackTrace stack) =>
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'night_inn',
        context: ErrorDescription('while asking for a permission'),
      ),
    );
