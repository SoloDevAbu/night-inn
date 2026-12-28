import 'package:ni_speech/src/messages.g.dart';
import 'package:ni_speech/src/speech_to_text.dart';

/// Speech to text on the phone.
class NativeSpeechToText implements SpeechToText {
  new([SpeechHostApi? host]) : _host = host ?? SpeechHostApi();

  final SpeechHostApi _host;

  @override
  Future<Transcription> transcribe(
    String clipPath, {
    String? languageCode,
  }) async {
    final result = await _host.transcribe(clipPath, languageCode);
    if (result.text case final text?) return Transcript(text);
    return TranscriptionFailed(result.problem ?? SpeechProblem.failed);
  }

  @override
  Future<void> cancelAll() => _host.cancelAll();
}
