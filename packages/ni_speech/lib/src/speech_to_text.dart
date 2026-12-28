import 'package:ni_speech/src/messages.g.dart';

sealed class Transcription {
  const new();
}

/// The words in a clip. Private: they never leave the phone unless the user
/// shares them, and never enter a log.
final class Transcript extends Transcription {
  const new(this.text);

  final String text;
}

final class TranscriptionFailed extends Transcription {
  const new(this.problem);

  final SpeechProblem problem;
}

/// Turns sleep talk into text without the internet.
abstract interface class SpeechToText {
  /// Clips are handled one after another, in the order they were asked for.
  /// They have the format that `NightSound.clipPath` in ni_night describes.
  /// [languageCode] is a code such as `en`. Leave it out to detect it.
  Future<Transcription> transcribe(String clipPath, {String? languageCode});

  /// Ends every request that has not finished with [SpeechProblem.cancelled].
  Future<void> cancelAll();
}
