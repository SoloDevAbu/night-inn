import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ni_speech/ni_speech.dart';
import 'package:path_provider/path_provider.dart';

/// Checks speech to text inside the real app. Real words are tested in
/// packages/ni_speech/android/src/androidTest, which has the clips for it.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('finds its model and hears nothing in silence', (_) async {
    final folder = await getTemporaryDirectory();
    final clip = File('${folder.path}/silence.wav');
    addTearDown(clip.deleteSync);
    final header = ByteData(44)..setUint32(0, 0x52494646); // RIFF
    clip.writeAsBytesSync([
      ...header.buffer.asUint8List(),
      ...Uint8List(3 * 32000),
    ]);

    // Without the model it would be failed.
    expect(
      await NativeSpeechToText().transcribe(clip.path),
      isA<TranscriptionFailed>().having(
        (result) => result.problem,
        'problem',
        SpeechProblem.noSpeech,
      ),
    );
  });
}
