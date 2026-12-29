import 'package:night_inn/features/health/night_saver.dart';

abstract final class HealthStrings {
  static const title = 'Health Connect';
  static const itemDetail = 'Share sleep with your other apps';

  static const intro =
      'Health Connect keeps health data from your apps in one place on your '
      'phone. Night Inn works fine without it.';
  static const loading = 'Knocking on the door...';
  static const statusFailed = 'Health Connect did not answer.';
  static const tryAgain = 'Try again';
  static const unsupported = 'This phone cannot use Health Connect.';
  static const needsInstall =
      'Health Connect needs to be installed or updated first.';
  static const install = 'Get Health Connect';
  static const installFailed = 'The store could not be opened.';

  static const saveNights = 'Save my nights';
  static const saveNightsDetail =
      'Writes when you slept, starting with the last $savedDays days';
  static const showOthers = 'Show other sleep';
  static const showOthersDetail = 'Sleep that your watch or other apps saved';

  static const refusedTitle = 'Not allowed yet';
  static const refused =
      'Night Inn has no permission for this. You can give it in Health '
      'Connect.';
  static const openSettings = 'Open Health Connect';
  static const settingsFailed = 'Health Connect could not be opened.';
  static const notNow = 'Not now';

  static const delete = 'Delete saved nights';
  static const deleteDetail = 'Removes them from Health Connect';
  static const deleteTitle = 'Delete saved nights?';
  static const deleteMessage =
      'All nights that Night Inn saved will be gone from Health Connect. Your '
      'inn keeps its nights, and other apps keep their sleep. Night Inn does '
      'not save these nights again.';
  static const deleteConfirm = 'Delete';
  static const deleted = 'The nights are gone from Health Connect.';
  static const deleteFailed = 'That did not work. Please try again.';

  static const othersTitle = 'Last 7 days';
  static const othersNone = 'No other app has saved any sleep.';
  static const othersFailed = 'The sleep could not be read.';

  static String session(DateTime localEnd, Duration asleep) {
    final hours = asleep.inHours;
    final minutes = asleep.inMinutes % 60;
    final length = hours == 0 ? '$minutes min' : '$hours h $minutes min';
    return '${_weekdays[localEnd.weekday - 1]} ${localEnd.day} '
        '${_months[localEnd.month - 1]}: $length';
  }

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  static const privacy = 'What happens to it';
  static const privacyDetail = 'How Night Inn uses your sleep data';

  /// Each with a heading. Keep in line with docs/PRIVACY.md and with what the
  /// app really does.
  static const privacyParts = [
    (
      'What Night Inn writes',
      'When you fell asleep, when you woke up, and breaks in between, such '
          'as time in your chosen apps after an emergency unlock. Only after '
          'you turn on "$saveNights". Never sounds, sleep talk or which '
          'apps you opened.',
    ),
    (
      'What Night Inn reads',
      'Sleep from the last 7 days that other apps saved. Only while "'
          '$showOthers" is on and you look at that screen.',
    ),
    (
      'Where it goes',
      'What Night Inn reads is shown to you and then forgotten. It is not '
          'saved, sent anywhere, sold or used for ads.',
    ),
    (
      'Your choice',
      'You can turn both off at any time and delete the nights that Night Inn '
          'saved. The inn works the same without them.',
    ),
  ];
}
