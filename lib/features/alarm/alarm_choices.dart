import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/settings/setting_provider.dart';

final NotifierProvider<SettingNotifier<bool>, bool> alarmOnProvider =
    settingProvider('alarm.on', true);

/// How many minutes the volume takes to rise.
final NotifierProvider<SettingNotifier<int>, int> alarmRampProvider =
    settingProvider('alarm.ramp_minutes', 1);

final NotifierProvider<SettingNotifier<int>, int> alarmSnoozeProvider =
    settingProvider('alarm.snooze_minutes', 9);

final NotifierProvider<SettingNotifier<int>, int> alarmMaxSnoozesProvider =
    settingProvider('alarm.max_snoozes', 3);

/// A night whose alarm must ring although the app no longer knows the night,
/// because its database was replaced while the user slept. Empty if none.
final NotifierProvider<SettingNotifier<String>, String> keptAlarmProvider =
    settingProvider(_keptAlarmKey, '');
const _keptAlarmKey = 'alarm.kept_night';

/// Stands for the night of whatever alarm is set, if the alarm did not say.
const anyKeptNight = '*';

/// Keeps the alarm of [nightId] while the database is replaced.
Future<void> keepAlarmOf(SettingsStore store, String nightId) =>
    store.write(_keptAlarmKey, nightId);

/// Like [keepAlarmOf], for an alarm that does not answer right now.
Future<void> keepAnyAlarm(SettingsStore store) =>
    keepAlarmOf(store, anyKeptNight);

final NotifierProvider<SettingNotifier<bool>, bool> alarmVibrateProvider =
    settingProvider('alarm.vibrate', true);
