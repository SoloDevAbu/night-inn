import 'package:night_inn/features/settings/settings_item.dart';

abstract final class SettingsStrings {
  static const title = 'Settings';

  static String section(SettingsSection section) => switch (section) {
    SettingsSection.inn => 'Your inn',
    SettingsSection.sleep => 'Sleep',
    SettingsSection.privacy => 'Privacy',
    SettingsSection.account => 'Account',
    SettingsSection.feedback => 'Sound and touch',
    SettingsSection.display => 'Display',
    SettingsSection.about => 'About',
  };

  static const innName = 'Name';
  static const innNameTitle = 'Name your inn';
  static const innNameHint = 'The Sleepy Bat';
  static const innNameEmpty = 'Even a haunted inn needs a name.';
  static const save = 'Save';
  static const cancel = 'Cancel';

  static const lessMotion = 'Less motion';
  static const lessMotionDetail =
      'Screens open at once and the inn stands still';

  static const version = 'Version';
  static String versionOf(String name, String build) => '$name ($build)';

  static const licenses = 'Licenses';
  static const licensesDetail = 'Work by others in this app';
  static const licensesLoading = 'Dusting off the papers...';
}
