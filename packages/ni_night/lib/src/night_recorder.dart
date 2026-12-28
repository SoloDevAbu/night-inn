import 'package:flutter/foundation.dart' show immutable;
import 'package:ni_night/src/messages.g.dart';

@immutable
class RecordingPlan {
  const new({
    required this.nightId,
    required this.until,
    required this.maxClipBytes,
  }) : assert(maxClipBytes > 0, 'There must be room for clips');

  final String nightId;
  final DateTime until;

  /// The most space that the clips of all nights together may use. The oldest
  /// clips make room for new ones.
  final int maxClipBytes;
}

/// Snoring or speech that was heard in a night.
@immutable
class NightSound {
  const new({
    required this.id,
    required this.nightId,
    required this.kind,
    required this.start,
    required this.duration,
    required this.confidence,
    this.clipPath,
  });

  final String id;
  final String nightId;
  final SoundKind kind;

  /// In UTC.
  final DateTime start;
  final Duration duration;

  /// How sure the detector is, from 0 to 1.
  final double confidence;

  /// A file in the app's private storage, or null once the audio is deleted.
  /// The file must never leave the phone unless the user shares it.
  final String? clipPath;

  @override
  bool operator ==(Object other) =>
      other is NightSound &&
      other.id == id &&
      other.nightId == nightId &&
      other.kind == kind &&
      other.start == start &&
      other.duration == duration &&
      other.confidence == confidence &&
      other.clipPath == clipPath;

  @override
  int get hashCode =>
      Object.hash(id, nightId, kind, start, duration, confidence, clipPath);
}

/// Listens for snoring and sleep talk after the user turned recording on.
///
/// Only short clips are kept, never the whole night. Everything stays on the
/// phone.
abstract interface class NightRecorder {
  Future<MicrophonePermission> microphonePermission();

  /// Asks the user, unless the answer is already final.
  Future<MicrophonePermission> requestMicrophone();

  /// Starts recording. A running plan is replaced only if this one starts.
  /// The app must be in front, because Android refuses the microphone to a
  /// service that starts in the background.
  Future<RecordingStart> start(RecordingPlan plan);

  Future<void> stop();

  /// The night that is being recorded now, if any.
  Future<String?> activeNight();

  /// The current state, then every change.
  Stream<RecorderState> states();

  /// What was heard in a night, oldest first.
  Future<List<NightSound>> sounds(String nightId);

  /// Plays a clip and completes when it ends. Playing another clip stops it.
  Future<ClipPlayback> playClip(String soundId);

  Future<void> stopClip();

  /// Deletes the audio of one sound and keeps when it was heard.
  Future<void> deleteClip(String soundId);

  /// Deletes the sounds and audio of one night.
  Future<void> deleteNight(String nightId);

  /// Deletes the sounds and audio of every night.
  Future<void> deleteAll();
}
