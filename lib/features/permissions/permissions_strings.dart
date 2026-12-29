import 'package:night_inn/features/permissions/permission_needs.dart';

abstract final class PermissionsStrings {
  static const title = 'Permissions';
  static const subtitle = 'What the inn may do, and why';
  static const intro =
      'The inn only asks for what the things you turned on need. Say no to any '
      'of them and the rest still works.';
  static const nothing =
      'Nothing that you turned on needs a permission right now.';
  static const failed = 'The phone did not say what is allowed.';
  static const loading = 'Looking under the doormat...';
  static const tryAgain = 'Try again';
  static const allowed = 'Allowed';
  static const notAllowed = 'Not allowed yet';

  static String name(InnPermission permission) => switch (permission) {
    InnPermission.usageAccess => 'Usage access',
    InnPermission.overlay => 'Show over other apps',
    InnPermission.exactAlarms => 'Ring on time',
    InnPermission.microphone => 'Microphone',
    InnPermission.notifications => 'Notifications',
    InnPermission.fullScreen => 'Alarm on the lock screen',
    InnPermission.unrestrictedBattery => 'Stay awake',
  };

  static String reason(PermissionNeed need) => switch (need.permission) {
    InnPermission.usageAccess =>
      'To notice at night when a blocked app opens, and to leave the time in '
          'your chosen apps after an emergency unlock out of your sleep. Which '
          'apps you use never leaves your phone.',
    InnPermission.overlay =>
      'To put the block screen in front of a blocked app.',
    InnPermission.exactAlarms =>
      'To wake you at your wake time. Without it the alarm cannot ring.',
    InnPermission.microphone =>
      'To hear snoring and sleep talk while the inn is open. The clips stay on '
          'this phone unless you share one.',
    InnPermission.notifications => _notifications(need.usedBy),
    InnPermission.fullScreen =>
      'To show the alarm over the lock screen instead of as a small '
          'notification.',
    InnPermission.unrestrictedBattery =>
      'Some phones stop apps at night to save battery. Then your blocked apps '
          'would open again.',
  };

  static String _notifications(Set<NightHelper> usedBy) => [
    if (usedBy.contains(NightHelper.blocking))
      'To keep the button that unlocks your apps within reach all night.',
    if (usedBy.contains(NightHelper.alarm))
      'To let you stop the alarm without opening the app.',
    if (usedBy.contains(NightHelper.recording)) _recordingNotice,
  ].join(' ');
  static const _recordingNotice =
      'Without them nothing is recorded, because you must always see when the '
      'microphone is on.';

  /// What to do on the screen of the phone that opens.
  static String howTo(InnPermission permission) => switch (permission) {
    InnPermission.usageAccess =>
      'A setting of your phone opens. Find Night Inn there and allow usage '
          'access.',
    InnPermission.overlay =>
      'A setting of your phone opens. Find Night Inn there and allow it to '
          'show over other apps.',
    InnPermission.exactAlarms =>
      'A setting of your phone opens. Turn on alarms and reminders.',
    InnPermission.microphone =>
      'Your phone asks you next. If a settings page opens instead, allow the '
          'microphone there under Permissions.',
    InnPermission.notifications =>
      'Your phone asks you next. If a settings page opens instead, turn on '
          'notifications there.',
    InnPermission.fullScreen =>
      'A setting of your phone opens. Allow full screen notifications.',
    InnPermission.unrestrictedBattery =>
      "Your phone's page about Night Inn opens. Look for the battery setting "
          'and choose unrestricted.',
  };

  static const allow = 'Allow';
  static const notNow = 'Not now';
  static const goOn = 'Go on';
  static const stillMissing =
      'It is not allowed yet. You can try again, or do it later under '
      'Settings, Permissions.';
  static const unavailable = 'This phone has no setting for that.';

  // Before the night.
  static const noticeTitle = 'The inn needs your OK';
  static String notice(Set<NightHelper> waiting) => [
    if (waiting.contains(NightHelper.blocking)) 'Your apps stay open tonight.',
    if (waiting.contains(NightHelper.recording)) 'The inn cannot listen.',
  ].join(' ');
}
