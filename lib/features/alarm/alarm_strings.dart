import 'package:ni_alarm/ni_alarm.dart';

abstract final class AlarmStrings {
  static const title = 'Gentle alarm';

  static const isOn = 'Wake me gently';
  static const isOnDetail = 'Rings at your wake time while the inn is open';
  static const off = 'Off';
  static const on = 'On';

  static const ramp = 'Gets louder over';
  static const snoozeLength = 'Snooze for';
  static const maxSnoozes = 'Snoozes allowed';
  static const vibrate = 'Vibrate too';
  static const vibrateDetail = 'Once the music is at its loudest';
  static String minutes(int count) =>
      count == 1 ? '1 minute' : '$count minutes';
  static String times(int count) => switch (count) {
    0 => 'None',
    1 => 'Once',
    _ => '$count times',
  };

  static const volumeHint =
      "The music follows your phone's alarm volume, even on silent. If you use "
      'Do Not Disturb, let it allow alarms.';
  static const silenced = 'Your phone is too quiet';
  static String silence(AlarmSilence silence) => switch (silence) {
    AlarmSilence.volume => 'The alarm volume is at zero. Turn it up.',
    AlarmSilence.totalSilence =>
      'Do Not Disturb is on total silence. Let it allow alarms.',
  };

  static const permissions = 'Needs your OK';
  static String permission(AlarmPermission permission) => switch (permission) {
    AlarmPermission.exactAlarms => 'Ring on time',
    AlarmPermission.notifications => 'Show the alarm',
    AlarmPermission.fullScreen => 'Show it on the lock screen',
  };
  static String permissionDetail(AlarmPermission permission) =>
      switch (permission) {
        AlarmPermission.exactAlarms =>
          'Without it the alarm cannot ring. Turn on "Alarms & reminders".',
        AlarmPermission.notifications =>
          'Without it you have to open the app to stop the music.',
        AlarmPermission.fullScreen =>
          'Without it you only see a small notification.',
      };
  static const cannotOpen =
      "Your phone did not open this setting. Look for Night Inn in the phone's "
      'settings.';

  static const goodMorning = 'Good morning, innkeeper';
  static const stop = "I'm up";
  static const snooze = 'Snooze';
  static const ringing = 'The inn is waking up';
  static String snoozingUntil(String time) => 'Snoozing until $time';
  static String snoozesLeft(int count) =>
      count == 1 ? '1 snooze left' : '$count snoozes left';

  static String ringsAt(String time) => 'Alarm at $time';
  static const noticeReady = 'Alarm at your wake time';
  static const noticeOff = 'Alarm is off';
  static const noticeBlocked = 'The alarm cannot ring yet';
  static const noticeBlockedDetail = 'Tap to allow it';
  static const noticeFailed = 'The alarm is not set';
  static const noticeFailedDetail = 'Use another alarm for this night';
  static String noticeMissed(String time) =>
      'Nobody answered the alarm at $time';
  static const noticeDone = 'The alarm is done for this night';
  static const noticeRinging = 'The alarm is ringing';
}
