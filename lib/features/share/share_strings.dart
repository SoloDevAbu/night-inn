import 'package:ni_media/ni_media.dart' show ExportProblem;
import 'package:night_inn/data/telemetry/analytics_event.dart'
    show RevealFormat;
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night_score.dart';

abstract final class ShareStrings {
  static const open = 'Share this morning';
  static const title = 'Share this morning';

  // The screen.
  static const video = 'Video';
  static const image = 'Image';
  static const loading = 'Setting up the camera...';
  static const nothing = 'There is nothing to share about this night yet.';
  static const shows = 'What it shows';
  static const showsAbout =
      'Your inn, its name, how the night went and who came. Never which apps '
      'you opened.';
  static const timeAsleep = 'How long I slept';

  static const talkTitle = 'Things you said';
  static const talkAboutVideo =
      'Not in the video, unless you add one. Then everyone who gets the video '
      'can hear and read it.';
  static const talkAboutImage =
      'Not in the image, unless you add one. Then everyone who gets the image '
      'can read it.';
  static String clip(String time, int seconds) => '$time, $seconds s';
  static const noWords = 'Nobody could make it out';
  static String quote(String words) => '"$words"';
  static const listen = 'Listen first';
  static const stopListening = 'Stop';
  static const playFailed = 'This clip cannot be played.';

  static const share = 'Share';
  static String making(RevealFormat format) => switch (format) {
    RevealFormat.video => 'Making the video',
    RevealFormat.image => 'Making the image',
  };
  static const cancel = 'Cancel';
  static const fileGone = 'The file is gone. Please try again.';
  static String problem(ExportProblem problem) => switch (problem) {
    ExportProblem.storageFull =>
      'There is too little free space on this phone.',
    ExportProblem.encoderUnavailable =>
      'This phone cannot make the video. An image works.',
    ExportProblem.unsupported => 'Sharing does not work on this phone.',
    ExportProblem.cancelled ||
    ExportProblem.busy ||
    ExportProblem.failed => 'That did not work. Please try again.',
  };

  static String describe(String inn, String grade, int guests) =>
      'Preview: $inn in the morning. $grade. ${checkedIn(guests)}';

  // In the video and the image.
  /// Also for a night of weeks ago.
  static const oneNight = 'One night at';
  static String grade(NightGrade grade) => switch (grade) {
    NightGrade.wonderful => 'A wonderful night',
    NightGrade.good => 'A good night',
    NightGrade.rough => 'A rough night',
    NightGrade.haunted => 'A haunted night',
  };
  static String asleep(String duration) => '$duration asleep';
  static const uninvited = 'Uninvited guests!';
  static String mess(AreaId area) => switch (area) {
    AreaId.lobby => 'Such a noise in the lobby.',
    AreaId.bedrooms => 'Such a noise in the bedrooms.',
    AreaId.kitchen => 'Such a noise in the kitchen.',
    AreaId.garden => 'Such a noise in the garden.',
    AreaId.tower => 'Such a noise in the tower.',
    AreaId.basement => 'Such a noise in the basement.',
  };
  static const firstVisit = 'First visit!';
  static const backAgain = 'Back again';
  static const nobody = 'Nobody checked in. The lamp stays on for them.';
  static String checkedIn(int guests) => switch (guests) {
    0 => 'Nobody checked in.',
    1 => '1 guest checked in.',
    _ => '$guests guests checked in.',
  };
  static const innkeeper = 'The innkeeper';
  static String heard(String speaker) => '$speaker heard';
  static const app = 'Night Inn';
  static const invitation = 'Sleep on time, and guests will come.';
}
