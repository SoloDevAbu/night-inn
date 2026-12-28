import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/settings/setting_provider.dart';

/// Whether finished nights are written to Health Connect. Off until the user
/// turns it on.
final NotifierProvider<SettingNotifier<bool>, bool> saveNightsProvider =
    settingProvider('health.save_nights', false);

/// Whether the sleep that other apps recorded is shown. Off until the user
/// turns it on.
final NotifierProvider<SettingNotifier<bool>, bool> showOtherSleepProvider =
    settingProvider('health.show_other_sleep', false);

/// The ids of recent nights that were written. Nights that the user has since
/// deleted stay in it, so that they do not come back.
final NotifierProvider<SettingNotifier<List<String>>, List<String>>
savedNightIdsProvider = settingProvider(
  'health.saved_night_ids',
  const <String>[],
);
