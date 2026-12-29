import 'dart:async';

import 'package:ni_speech/src/messages.g.dart';
import 'package:ni_speech/src/speech_to_text.dart';

/// Knows only the words in [texts].
class FakeSpeechToText implements SpeechToText {
  /// What is said in each clip, by path. An empty text means no words.
  final Map<String, String> texts = {};

  /// Set to make every request fail for this reason.
  SpeechProblem? problem;

  /// Set to true to keep requests waiting until [finish] or [cancelAll].
  bool isSlow = false;

  /// Set to true to let cancelled requests also wait until [finish], as on a
  /// phone that is busy with something it cannot interrupt.
  bool isSlowToCancel = false;

  /// The path of every clip that was asked for, in order.
  final List<String> requests = [];

  final List<(String, Completer<Transcription>)> _waiting = [];
  final List<Completer<Transcription>> _cancelled = [];

  /// Answers every waiting request.
  void finish() {
    for (final (clipPath, completer) in _takeWaiting()) {
      completer.complete(_answer(clipPath));
    }
    _endCancelled();
  }

  List<(String, Completer<Transcription>)> _takeWaiting() {
    final waiting = [..._waiting];
    _waiting.clear();
    return waiting;
  }

  Transcription _answer(String clipPath) {
    if (problem case final problem?) return TranscriptionFailed(problem);
    return switch (texts[clipPath]) {
      null => const TranscriptionFailed(SpeechProblem.clipMissing),
      '' => const TranscriptionFailed(SpeechProblem.noSpeech),
      final text => Transcript(text),
    };
  }

  @override
  Future<Transcription> transcribe(
    String clipPath, {
    String? languageCode,
  }) async {
    requests.add(clipPath);
    if (!isSlow) return _answer(clipPath);
    final completer = Completer<Transcription>();
    _waiting.add((clipPath, completer));
    return await completer.future;
  }

  @override
  Future<void> cancelAll() async {
    _cancelled.addAll([for (final (_, completer) in _takeWaiting()) completer]);
    if (!isSlowToCancel) _endCancelled();
  }

  void _endCancelled() {
    for (final completer in _cancelled) {
      completer.complete(const TranscriptionFailed(SpeechProblem.cancelled));
    }
    _cancelled.clear();
  }
}
