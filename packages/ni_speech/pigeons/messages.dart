import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/messages.g.dart',
    dartPackageName: 'ni_speech',
    kotlinOut: 'android/src/main/kotlin/com/solodevabu/ni_speech/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.solodevabu.ni_speech'),
  ),
)
enum SpeechProblem {
  /// The clip holds no words.
  noSpeech,
  clipMissing,
  cancelled,
  failed,

  /// Other apps need the memory right now. Worth another try later.
  tooLittleMemory,

  /// This phone or build cannot turn speech into text.
  unsupported,
}

class TranscriptionMessage {
  const new({this.text, this.problem});

  final String? text;

  /// Set when [text] is not.
  final SpeechProblem? problem;
}

@HostApi()
abstract class SpeechHostApi {
  @async
  TranscriptionMessage transcribe(String clipPath, String? languageCode);

  @async
  void cancelAll();
}
