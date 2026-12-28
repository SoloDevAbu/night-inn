import 'package:night_inn/domain/recording/sound_clip.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/features/recording/night_recording.dart';
import 'package:night_inn/features/recording/night_sounds.dart';

abstract final class RecordingStrings {
  static const title = 'Night recording';

  static const noticeTitle = 'The inn is listening';
  static const noticeMessage =
      'Keeps short clips of snoring and sleep talk on this phone';
  static const noticeStop = 'Stop listening';

  static const listen = 'Listen at night';
  static const about =
      'Night Inn listens while the inn is open and keeps short clips of '
      'snoring and sleep talk. They stay on this phone, and you can delete '
      'them at any time. When they take up 100 MB, the oldest are deleted.';

  static String status(RecordingStatus status) => switch (status) {
    RecordingStatus.off => 'Off',
    RecordingStatus.ready => 'Starts when you open the inn',
    RecordingStatus.recording => 'Listening now',
    RecordingStatus.paused => 'Waiting for another app to free the microphone',
    RecordingStatus.stopped => 'Stopped for tonight',
    RecordingStatus.needsMicrophone => 'Needs the microphone',
    RecordingStatus.needsNotice => 'Needs to show a notice while listening',
    RecordingStatus.microphoneBusy => 'Another app is using the microphone',
    RecordingStatus.storageFull => 'Not enough space on this phone',
    RecordingStatus.unsupported => 'This phone cannot record at night',
  };

  static const listenAgain = 'Listen again';
  static const allowMicrophone = 'Allow the microphone';

  static const allowNotice = 'Allow the notice';
  static const noticeHiddenTitle = 'The notice is blocked';
  static const noticeHidden =
      'Night Inn only listens while a notice shows it, so that you always '
      'know and can stop it. Open the settings, then Notifications, and allow '
      'them.';

  static const consentTitle = 'Listen while you sleep?';
  static const consent =
      'While the inn is open, the microphone is on until your wake time. '
      'Only short clips of snoring and speech are kept, never the whole '
      'night.\n\n'
      'Clips never leave this phone unless you share one.\n\n'
      'Anyone else in the room may be recorded too, so ask them first.';
  static const consentYes = 'Turn on';
  static const consentNo = 'Not now';

  static const deniedTitle = 'The microphone is off';
  static const denied =
      'Android no longer lets Night Inn ask. Open the settings, then '
      'Permissions, and allow the microphone.';
  static const openSettings = 'Open settings';
  static const deniedToast = 'Without the microphone, the inn cannot listen.';

  static const empty = 'No clips yet. Snore away!';
  static const loadFailed = 'The clips could not be loaded.';

  static String kind(SoundKind kind) => switch (kind) {
    SoundKind.snoring => 'Snoring',
    SoundKind.sleepTalk => 'Sleep talk',
  };

  static String play(String clip) => 'Play $clip';
  static String stop(String clip) => 'Stop $clip';
  static String delete(String clip) => 'Delete $clip';
  static String clip(SoundKind kind, String time) =>
      '${RecordingStrings.kind(kind)} at $time';

  static const deleteTitle = 'Delete this clip?';
  static const deleteMessage = 'It is gone for good.';
  static const deleteYes = 'Delete';
  static const deleteAll = 'Delete all recordings';
  static const deleteAllTitle = 'Delete all recordings?';
  static const deleteAllMessage =
      'Every clip, its text and the notes on when you snored or talked are '
      'gone for good. If the inn is listening now, it goes on.';
  static const deleteAllYes = 'Delete all';
  static const deletedAll = 'All recordings are deleted.';
  static const deleteFailed = 'Some of it could not be deleted. Try again.';
  static const playFailed = 'This clip cannot be played.';

  static const _weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  static String night(LocalDate date) =>
      '${_weekdays[date.weekday - 1]} ${date.day} ${_months[date.month - 1]}';

  static String time(int hour, int minute, {required bool is24Hour}) {
    final minutes = '$minute'.padLeft(2, '0');
    if (is24Hour) return '${'$hour'.padLeft(2, '0')}:$minutes';
    return '${(hour + 11) % 12 + 1}:$minutes ${hour < 12 ? 'AM' : 'PM'}';
  }

  static String length(Duration length) {
    if (length < const Duration(minutes: 1)) {
      return '${length.inSeconds < 1 ? 1 : length.inSeconds} s';
    }
    final minutes = length.inMinutes % 60;
    if (length.inHours == 0) return '$minutes min';
    return minutes == 0
        ? '${length.inHours} h'
        : '${length.inHours} h $minutes min';
  }

  static String summary(NightSounds sounds) => [
    if (sounds.snoring > Duration.zero) 'Snored for ${length(sounds.snoring)}.',
    if (sounds.talks == 1) 'Talked once.',
    if (sounds.talks > 1) 'Talked ${sounds.talks} times.',
    if (sounds.brokeOff) 'Part of this night was not recorded.',
  ].join(' ');
}
