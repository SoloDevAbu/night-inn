import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ni_alarm/ni_alarm.dart';
import 'package:night_inn/features/native/native.dart';

/// What the phone's alarm is doing. The phone remembers it, so the first value
/// after a start already tells whether the alarm was stopped or missed.
final alarmStatusProvider = StreamProvider<AlarmStatus>(
  (ref) => ref.watch(gentleAlarmProvider).statuses(),
);

/// Looked up again whenever the app comes back to the front, because the user
/// gives and takes permissions outside the app.
final missingAlarmPermissionsProvider = FutureProvider<Set<AlarmPermission>>((
  ref,
) {
  _refreshOnResume(ref);
  return ref.watch(gentleAlarmProvider).missingPermissions();
});

/// Looked up again whenever the app comes back to the front, like the
/// permissions.
final alarmSilencesProvider = FutureProvider<Set<AlarmSilence>>((ref) {
  _refreshOnResume(ref);
  return ref.watch(gentleAlarmProvider).silences();
});

void _refreshOnResume(Ref ref) {
  final lifecycle = AppLifecycleListener(onResume: ref.invalidateSelf);
  ref.onDispose(lifecycle.dispose);
}
