import 'package:night_inn/app/recovery/app_starter.dart';

abstract final class RecoveryStrings {
  static const brokenPart = 'A ghost got into this part. The rest still works.';

  static String title(StartProblem problem) => switch (problem) {
    StartProblem.settings => 'The key board fell down',
    StartProblem.innDamaged => 'The guest book is torn',
    StartProblem.innTooNew => 'This key is too old',
    StartProblem.storageFull => 'The cellar is full',
    StartProblem.keepsClosing => 'The door keeps slamming',
    StartProblem.unknown => 'The door is stuck',
  };

  static String message(
    StartProblem problem, {
    required bool hasCopy,
  }) => switch (problem) {
    StartProblem.settings =>
      'Night Inn cannot read its settings. Your inn, guests and nights are '
          'kept apart from them, so this did not touch them.',
    StartProblem.innDamaged when hasCopy =>
      'The file with your inn is damaged or gone. There is a copy of it on '
          'this phone.',
    StartProblem.innDamaged =>
      'The file with your inn is damaged, and there is no copy on this phone. '
          'If you added an email, your inn may also be online.',
    StartProblem.innTooNew =>
      'Your inn is fine, but a newer version of Night Inn has used it. Update '
          'the app to open it again.',
    StartProblem.storageFull =>
      'Your phone has no space left, so Night Inn cannot open. Your inn is '
          'safe. Delete or move something else, then try again.',
    StartProblem.keepsClosing =>
      'Night Inn closed by itself the last few times. Your inn is still here. '
          'Starting with only the basics may get you in.',
    StartProblem.unknown =>
      'Night Inn cannot open right now. Nothing was deleted. Try again, '
          'restart your phone, or look for an update of the app.',
  };

  static const tryAgain = 'Try again';
  static const working = 'One moment...';
  static const failed = 'That did not work.';

  static const basics = 'Start with the basics';
  static const basicsDetail =
      'Nights, the alarm and blocked apps work as always. Friends, purchases, '
      'recording, sounds and the widget wait until you open the app again.';
  static const startAll = 'Start as usual';

  static String bringBack(DateTime day) =>
      'Bring back the inn of ${day.day} ${_months[day.month - 1]}';
  static const bringBackTitle = 'Bring back the copy?';
  static const bringBackMessage =
      'What happened in your inn after that day is lost, and the damaged file '
      'is deleted. Your recordings stay. What was said in them is written '
      'down again.';
  static const bringBackConfirm = 'Bring it back';

  static const newInn = 'Start a new inn';
  static const newInnTitle = 'Start a new inn?';
  static String newInnMessage({required bool hasCopy}) =>
      '$_newInnDeletes ${hasCopy ? '$_newInnCopy ' : ''}$_newInnOnline';
  static const _newInnDeletes =
      'The damaged file with your inn, guests, coins and nights is deleted for '
      'good.';
  static const _newInnCopy =
      'The copy stays on this phone until your first night in the new inn, but '
      'you can no longer go back to it.';
  static const _newInnOnline =
      'If you added an email, open Settings and then Account afterwards to '
      'bring back the inn that is saved online.';
  static const newInnConfirm = 'Delete and start anew';

  static const newSettings = 'Start with new settings';
  static const newSettingsTitle = 'Start with new settings?';
  static const newSettingsMessage =
      'Your inn stays. Everything you chose in the app goes back to how it '
      'was on the first day, so choose the apps to block again. Recording and '
      'sharing are off until you turn them on.';
  static const newSettingsConfirm = 'Use new settings';

  static const meanwhile = 'In the meantime';
  static const appsOpen = 'No app is blocked.';
  static const appsUnknown = 'Some apps may still be blocked.';
  static const unlock = 'Emergency unlock';
  static const unlockFailed =
      'That did not work. Use the unlock button in the notification or on the '
      'block screen.';
  static const alarmSet = 'Your alarm is still set, and rings without the app.';
  static const alarmRinging = 'Your alarm is ringing.';
  static const alarmStop = "I'm up";
  static const alarmSnooze = 'Snooze';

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
}
