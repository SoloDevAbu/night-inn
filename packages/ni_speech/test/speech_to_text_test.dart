import 'package:flutter_test/flutter_test.dart';
import 'package:ni_speech/ni_speech.dart';
import 'package:ni_speech/ni_speech_fake.dart';
import 'package:ni_speech/src/messages.g.dart';

/// Runs the same expectations against the fake and against the native client,
/// whose Android side is played by the fake. So the two cannot drift apart, and
/// everything that crosses to Android and back is checked.
void main() {
  group('fake', () => _contract((phone) => phone));
  group('native', () => _contract((phone) => NativeSpeechToText(_Host(phone))));
}

void _contract(SpeechToText Function(FakeSpeechToText phone) create) {
  late FakeSpeechToText phone;
  late SpeechToText speech;

  setUp(() {
    phone = FakeSpeechToText()
      ..texts['/clips/1.wav'] = 'No more soup, Your Majesty.'
      ..texts['/clips/2.wav'] = '';
    speech = create(phone);
  });

  Matcher failedWith(SpeechProblem problem) => isA<TranscriptionFailed>()
      .having((result) => result.problem, 'problem', problem);

  test('returns the words', () async {
    expect(
      await speech.transcribe('/clips/1.wav', languageCode: 'en'),
      isA<Transcript>().having(
        (result) => result.text,
        'text',
        'No more soup, Your Majesty.',
      ),
    );
  });

  test('says why there are none', () async {
    expect(
      await speech.transcribe('/clips/2.wav'),
      failedWith(SpeechProblem.noSpeech),
    );
    expect(
      await speech.transcribe('/clips/gone.wav'),
      failedWith(SpeechProblem.clipMissing),
    );
    phone.problem = SpeechProblem.unsupported;
    expect(
      await speech.transcribe('/clips/1.wav'),
      failedWith(SpeechProblem.unsupported),
    );
  });

  test('cancels everything that waits, and works again after', () async {
    phone.isSlow = true;
    final requests = [
      speech.transcribe('/clips/1.wav'),
      speech.transcribe('/clips/2.wav'),
    ];
    await pumpEventQueue();
    await speech.cancelAll();
    expect(
      await Future.wait(requests),
      everyElement(failedWith(SpeechProblem.cancelled)),
    );

    final later = speech.transcribe('/clips/1.wav');
    await pumpEventQueue();
    phone.finish();
    expect(await later, isA<Transcript>());
  });
}

class _Host extends SpeechHostApi {
  new(this._phone);

  final FakeSpeechToText _phone;

  @override
  Future<TranscriptionMessage> transcribe(
    String clipPath,
    String? languageCode,
  ) async =>
      switch (await _phone.transcribe(clipPath, languageCode: languageCode)) {
        Transcript(:final text) => TranscriptionMessage(text: text),
        TranscriptionFailed(:final problem) => TranscriptionMessage(
          problem: problem,
        ),
      };

  @override
  Future<void> cancelAll() => _phone.cancelAll();
}
