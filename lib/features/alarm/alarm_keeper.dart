import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ni_alarm/ni_alarm.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/features/alarm/alarm_choices.dart';
import 'package:night_inn/features/alarm/alarm_status.dart';
import 'package:night_inn/features/alarm/alarm_strings.dart';
import 'package:night_inn/features/native/native.dart';

/// Only what the alarm needs, so that events during the night do not set it
/// again.
final _openNightProvider = StreamProvider<({String id, PlannedNight plan})?>(
  (ref) => ref
      .watch(nightRepositoryProvider)
      .watchOpen()
      .map((night) => night == null ? null : (id: night.id, plan: night.plan))
      .distinct(),
);

/// Keeps the phone's alarm in step with the open night and the user's choices:
/// opening the inn sets it and closing the inn removes it. Runs from the start,
/// so it also repairs an alarm that was not set because the app was killed.
///
/// Holds how setting the alarm went, or null if none is wanted.
final alarmKeeperProvider = FutureProvider<AlarmScheduling?>((ref) async {
  final alarm = ref.watch(gentleAlarmProvider);
  final isOn = ref.watch(alarmOnProvider);
  final ramp = Duration(minutes: ref.watch(alarmRampProvider));
  final snooze = Duration(minutes: ref.watch(alarmSnoozeProvider));
  final maxSnoozes = ref.watch(alarmMaxSnoozesProvider);
  final vibrate = ref.watch(alarmVibrateProvider);
  final keptNight = ref.watch(keptAlarmProvider);
  // Read below, and only up to date while somebody listens.
  ref.listen(alarmStatusProvider, (_, _) {});
  // Tries again once the user has allowed it.
  final permission = ref.watch(
    missingAlarmPermissionsProvider.selectAsync(
      (missing) => !missing.contains(AlarmPermission.exactAlarms),
    ),
  );
  final night = await ref.watch(_openNightProvider.future);
  await permission;
  // After each wait, a newer run may have taken over with newer choices.
  if (!ref.mounted) return null;

  if (keptNight == anyKeptNight) {
    // Watched, to try again if it still does not answer.
    final status = await ref.watch(alarmStatusProvider.future);
    if (!ref.mounted) return null;
    // Runs again with the answer. Until then the alarm stays as it is.
    await ref
        .read(keptAlarmProvider.notifier)
        .set(status.phase == AlarmPhase.none ? '' : status.nightId ?? '');
    return null;
  }
  if (night == null && isOn && keptNight.isNotEmpty) {
    final status = await ref.read(alarmStatusProvider.future);
    if (!ref.mounted) return null;
    if (status.nightId == keptNight && status.phase != AlarmPhase.none) {
      return AlarmScheduling.scheduled;
    }
  }
  if (night == null || !isOn) {
    await alarm.cancel();
    return null;
  }
  final status = await ref.read(alarmStatusProvider.future);
  if (!ref.mounted) return null;
  if (status.nightId == night.id) {
    final isAnswered = status.stoppedAt != null || status.missedAt != null;
    final hasRung =
        status.phase == AlarmPhase.ringing ||
        status.phase == AlarmPhase.snoozed;
    // Setting it again would silence it, or wake the user twice.
    if (isAnswered || hasRung) return AlarmScheduling.scheduled;
  }
  return await alarm.schedule(
    AlarmPlan(
      nightId: night.id,
      wakeAt: _localWakeTime(night.plan),
      text: AlarmText(
        title: AlarmStrings.goodMorning,
        stopLabel: AlarmStrings.stop,
        snoozeLabel: AlarmStrings.snooze,
      ),
      ramp: ramp,
      snooze: snooze,
      maxSnoozes: maxSnoozes,
      vibrate: vibrate,
    ),
  );
});

WallTime _localWakeTime(PlannedNight plan) {
  final local = plan.wakeTime.add(plan.wakeOffset);
  return WallTime(local.year, local.month, local.day, local.hour, local.minute);
}
