import 'package:ni_blocking/ni_blocking.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/features/blocking/night_blocking.dart';

abstract final class BlockingStrings {
  static const title = 'Blocked apps';

  static const tonight = 'Tonight';
  static String status(NightBlocking status) => switch (status) {
    NightBlocking.off =>
      'When you open the inn for the night, the apps you chose stay closed '
          'until morning.',
    NightBlocking.on => 'Your apps are closed until morning. Sleep well!',
    NightBlocking.unlocked =>
      'You unlocked your apps. They stay open for the rest of this night.',
    NightBlocking.nothingChosen =>
      'The inn is open, but there is no app to keep closed.',
    NightBlocking.permissionMissing =>
      'Your apps are not blocked tonight, because the inn is missing a '
          'permission. See below.',
    NightBlocking.unsupported => 'This phone cannot block apps.',
    NightBlocking.unknown =>
      'The inn could not check on your apps. If one is closed and you need it, '
          'unlock it here.',
  };

  static const unlock = 'Emergency unlock';
  static const unlockTitle = 'Unlock your apps?';
  static const unlockMessage =
      'They open right away and stay open for the rest of the night. No '
      'monster comes because of it, but time in them is no sleep.';
  static const unlockConfirm = 'Unlock now';
  static const unlockCancel = 'Keep them closed';
  static const unlockFailed =
      'That did not work. Use the unlock button in the notification or on the '
      'block screen.';

  static const apps = 'Apps to block';
  static String chosen(int count) => switch (count) {
    0 => 'None yet',
    1 => '1 app',
    _ => '$count apps',
  };

  static const permissions = 'The inn needs a hand';
  static String permission(BlockingPermission permission) =>
      switch (permission) {
        BlockingPermission.usageAccess => 'Usage access',
        BlockingPermission.overlay => 'Show over other apps',
        BlockingPermission.notifications => 'Notifications (optional)',
        BlockingPermission.unrestrictedBattery => 'Stay awake (optional)',
      };
  static String permissionReason(BlockingPermission permission) =>
      switch (permission) {
        BlockingPermission.usageAccess =>
          'To notice when a blocked app opens, and to leave the time in your '
              'chosen apps after an emergency unlock out of your sleep. This '
              'never leaves your phone.',
        BlockingPermission.overlay => 'To put the block screen in front of it.',
        BlockingPermission.notifications =>
          'To keep the emergency unlock within reach all night.',
        BlockingPermission.unrestrictedBattery =>
          'So that the phone does not send the night watch home early.',
      };
  static const permissionUnavailable = 'This phone has no setting for that.';

  static const search = 'Search';
  static const searchHint = 'Name of an app';
  static const loadingApps = 'Knocking on every door...';
  static const noApps = 'There is no app here that can be blocked.';
  static const appsFailed = 'The list of apps could not be loaded.';
  static const retry = 'Try again';
  static String noMatch(String query) => 'No app is called "$query".';
  static const lockedTonight =
      'The inn is open. Changes count from the next night.';
  static const saveFailed = 'Your choice could not be saved.';

  static const attempts = 'Night log';
  static const attemptsDetail = 'Which apps you tried to open';
  static const attemptsPrivate =
      'Only you can see this. It stays on this phone, for 30 days at most.';
  static const loadingAttempts = 'Turning the pages...';
  static const noAttempts = 'Nothing here. The nights were quiet.';
  static const attemptsFailed = 'The night log could not be opened.';
  static const goneApp = 'An app that is gone';
  static const unlocked = 'Emergency unlock';
  static const interrupted = 'The night watch was away for a while';
  static const clear = 'Delete the log';
  static const clearTitle = 'Delete the night log?';
  static const clearMessage =
      'The names of the apps are gone for good. Your nights still remember '
      'when a blocked app opened and when you used unlocked ones, but not '
      'which. Your inn stays as it is.';
  static const clearConfirm = 'Delete';
  static const clearFailed = 'Not everything could be deleted. Try again.';

  static const _weekdays = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];
  static const _months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];
  static String date(LocalDate date) =>
      '${_weekdays[date.weekday - 1]}, ${date.day} ${_months[date.month - 1]}';

  static String time(int hour, int minute, {required bool is24Hour}) {
    final minutes = '$minute'.padLeft(2, '0');
    if (is24Hour) return '${'$hour'.padLeft(2, '0')}:$minutes';
    final period = hour < 12 ? DesignStrings.am : DesignStrings.pm;
    return '${(hour + 11) % 12 + 1}:$minutes $period';
  }
}
