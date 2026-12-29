import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ni_speech/ni_speech.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/recording/recording_repository.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/domain/recording/sound_clip.dart';
import 'package:night_inn/features/native/native.dart';

/// The ids of clips that a try was started for and did not end well, once for
/// each try. Saved before each try, because a clip could end the whole app. A
/// try that was interrupted, such as by leaving the app, is taken back.
final NotifierProvider<SettingNotifier<List<String>>, List<String>>
_triesProvider = settingProvider('transcripts.tries', const []);

/// Turns sleep talk into text once the inn is closed and while the app is on
/// the screen, and saves it as [SoundClip.transcript]. An empty text means that
/// no words were understood. Null means that it was not tried yet, or that this
/// phone cannot do it.
///
/// Runs from the start of the app. Its state is whether it is writing now.
final sleepTalkWriterProvider = NotifierProvider<SleepTalkWriter, bool>(
  SleepTalkWriter.new,
);

class SleepTalkWriter extends Notifier<bool> {
  /// After that many tries, in as many runs of the app, a clip is left alone.
  static const int maxTries = 3;

  /// Clips that did not work out. They are tried again when the app starts.
  final Set<String> _skipped = {};
  String? _current;
  bool _isOpen = true;
  bool _isHidden = false;
  bool _isUnsupported = false;
  bool _lacksMemory = false;
  bool _isRunning = false;
  bool _runAgain = false;

  RecordingRepository get _clips => ref.read(recordingRepositoryProvider);
  SpeechToText get _speech => ref.read(speechToTextProvider);

  bool get _mayWork =>
      ref.mounted && !_isOpen && !_isHidden && !_isUnsupported && !_lacksMemory;

  @override
  bool build() {
    final speech = ref.watch(speechToTextProvider);
    final openNight = ref.watch(nightRepositoryProvider).watchOpen().listen((
      night,
    ) {
      _isOpen = night != null;
      if (_isOpen) {
        // The night is for sleeping, also for the phone.
        if (_current != null) unawaited(speech.cancelAll());
      } else {
        unawaited(_run());
      }
    });
    final clips = ref.watch(recordingRepositoryProvider).watchAll().listen((
      clips,
    ) {
      // Nobody may go on listening to a clip that the user deleted.
      if (_current != null && !clips.any((clip) => clip.id == _current)) {
        unawaited(speech.cancelAll());
      }
      unawaited(_run());
    });
    _isHidden = _hides(WidgetsBinding.instance.lifecycleState);
    final lifecycle = AppLifecycleListener(onStateChange: _onLifecycle);
    ref
      ..onDispose(lifecycle.dispose)
      ..onDispose(openNight.cancel)
      ..onDispose(clips.cancel)
      ..onDispose(() {
        if (_current != null) unawaited(speech.cancelAll());
      });
    return false;
  }

  static bool _hides(AppLifecycleState? state) => switch (state) {
    AppLifecycleState.hidden ||
    AppLifecycleState.paused ||
    AppLifecycleState.detached => true,
    AppLifecycleState.resumed || AppLifecycleState.inactive || null => false,
  };

  void _onLifecycle(AppLifecycleState lifecycle) {
    final isHidden = _hides(lifecycle);
    if (isHidden == _isHidden) return;
    _isHidden = isHidden;
    if (!isHidden) {
      _lacksMemory = false;
      unawaited(_run());
    } else if (_current case final current?) {
      // Android may end a hidden app at any time, which would look as if the
      // clip had done it. Cancelling can take seconds, so this does not wait.
      unawaited(_setTries([...ref.read(_triesProvider)]..remove(current)));
      unawaited(_speech.cancelAll());
    }
  }

  Future<void> _run() async {
    _runAgain = true;
    if (_isRunning) return;
    _isRunning = true;
    try {
      while (_runAgain && ref.mounted) {
        _runAgain = false;
        while (await _writeNext()) {}
      }
    } finally {
      _isRunning = false;
      if (ref.mounted) state = false;
    }
  }

  /// Returns whether there may be more to do.
  Future<bool> _writeNext() async {
    if (!_mayWork) return false;
    final clips = await _clips.loadAll();
    if (!_mayWork) return false;
    final clip = _choose(clips);
    if (clip == null) return false;

    final ids = {for (final clip in clips) clip.id};
    final tries = [...ref.read(_triesProvider).where(ids.contains)];
    if (tries.where((id) => id == clip.id).length >= maxTries) {
      return await _finish(clip, '');
    }
    state = true;
    _current = clip.id;
    try {
      await _setTries([...tries, clip.id]);
      if (!ref.mounted) return false;
      final result = _mayWork
          ? await _transcribe(clip)
          : const TranscriptionFailed(SpeechProblem.cancelled);
      if (!ref.mounted) return false;
      switch (result) {
        case Transcript(:final text):
          return await _finish(clip, text);
        case TranscriptionFailed(problem: SpeechProblem.noSpeech):
          return await _finish(clip, '');
        case TranscriptionFailed(problem: SpeechProblem.failed):
          _skipped.add(clip.id);
        case TranscriptionFailed(problem: SpeechProblem.cancelled):
          await _setTries(tries);
        case TranscriptionFailed(problem: SpeechProblem.clipMissing):
          _skipped.add(clip.id);
          await _setTries(tries);
        case TranscriptionFailed(problem: SpeechProblem.unsupported):
          _isUnsupported = true;
          await _setTries(tries);
        case TranscriptionFailed(problem: SpeechProblem.tooLittleMemory):
          _lacksMemory = true;
          await _setTries(tries);
      }
      return true;
    } finally {
      _current = null;
    }
  }

  /// The last night comes first, because the user is waiting for it.
  SoundClip? _choose(List<SoundClip> clips) {
    final waiting = clips.where(
      (clip) =>
          clip.kind == SoundKind.sleepTalk &&
          clip.transcript == null &&
          !_skipped.contains(clip.id),
    );
    if (waiting.isEmpty) return null;
    final night = waiting.last.nightId;
    return waiting.firstWhere((clip) => clip.nightId == night);
  }

  Future<Transcription> _transcribe(SoundClip clip) async {
    try {
      return await _speech.transcribe(_clips.fileOf(clip).path);
    } on PlatformException {
      return const TranscriptionFailed(SpeechProblem.failed);
    }
  }

  /// Does nothing to a clip that the user deleted in the meantime.
  Future<bool> _finish(SoundClip clip, String text) async {
    try {
      await _clips.saveTranscript(clip.id, text);
    } on RecordingNotSaved catch (error, stackTrace) {
      _skipped.add(clip.id);
      // The error holds nothing that was said.
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stackTrace,
          library: 'night_inn',
          context: ErrorDescription('while saving sleep talk'),
        ),
      );
      return true;
    }
    if (!ref.mounted) return false;
    await _setTries([...ref.read(_triesProvider).where((id) => id != clip.id)]);
    return true;
  }

  Future<void> _setTries(List<String> tries) =>
      ref.read(_triesProvider.notifier).set(tries);
}
