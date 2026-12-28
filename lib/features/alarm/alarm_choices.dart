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

final NotifierProvider<SettingNotifier<bool>, bool> alarmVibrateProvider =
    settingProvider('alarm.vibrate', true);
