import 'package:flutter/foundation.dart' show immutable;
import 'package:ni_night/src/messages.g.dart';

@immutable
class RecordingPlan {
  const new({
    required this.nightId,
    required this.until,
    required this.maxClipBytes,
    required this.notice,
  }) : assert(maxClipBytes > 0, 'There must be room for clips');

  final String nightId;
  final DateTime until;

  /// The most space that the clips of all nights together may use. The oldest
  /// clips make room for new ones.
  final int maxClipBytes;
  final RecordingNotice notice;
}

/// How much of a night was recorded, so that a recording that broke off is not
/// taken for a quiet night.
@immutable
class RecordingReport {
  const new({
    required this.nightId,
    required this.start,
    this.missed = Duration.zero,
    this.endedAt,
    this.end,
  });

  final String nightId;

  /// In UTC.
  final DateTime start;

  /// How long nothing was heard after [start], because something else had the
  /// microphone or recording broke off and was started again.
  final Duration missed;

  /// In UTC. Null while the night is recorded. After an interruption, the last
  /// time that recording is known to have worked.
  final DateTime? endedAt;

  /// Null while the night is recorded.
  final RecordingEnd? end;

  @override
  bool operator ==(Object other) =>
      other is RecordingReport &&
      other.nightId == nightId &&
      other.start == start &&
      other.missed == missed &&
      other.endedAt == endedAt &&
      other.end == end;

  @override
  int get hashCode => Object.hash(nightId, start, missed, endedAt, end);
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
  /// It is a WAV file with 16 kHz mono signed 16-bit little-endian PCM, which
  /// ni_speech and ni_media rely on.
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
  /// Also asks for notices, see [requestNotice].
  Future<MicrophonePermission> requestMicrophone();

  /// Whether the user would see the notice. It is the sign that the microphone
  /// is on, so [start] refuses without it.
  Future<bool> canShowNotice();

  /// Asks to show the notice, if Android lets the app ask. Returns whether it
  /// can be shown now. If not, only the settings can change that.
  Future<bool> requestNotice();

  /// Opens the phone's settings for this app, where every no can be
  /// changed.
  Future<void> openAppSettings();

  /// Starts recording. A running plan is replaced only if this one starts.
  /// The app must be in front, because Android refuses the microphone to a
  /// service that starts in the background. So a recording that broke off stays
  /// off until the app opens and starts the same night again, which continues
  /// its [report].
  Future<RecordingStart> start(RecordingPlan plan);

  Future<void> stop();

  /// The night that is being recorded now, if any.
  Future<String?> activeNight();

  /// The current state, then every change.
  Stream<RecorderState> states();

  /// How the recording of a night went, or null if it never started.
  Future<RecordingReport?> report(String nightId);

  /// What was heard in a night, oldest first.
  Future<List<NightSound>> sounds(String nightId);

  /// Plays a clip and completes when it ends. Playing another clip stops it.
  Future<ClipPlayback> playClip(String soundId);

  Future<void> stopClip();

  /// Deletes the audio of one sound and keeps when it was heard. A clip that is
  /// playing stops if it is deleted, here and below.
  Future<void> deleteClip(String soundId);

  /// Deletes the sounds, audio and report of one night. If it is being
  /// recorded, that stops first.
  /// Throws a PlatformException if the phone refused to delete a file, here and
  /// for the other deletions.
  Future<void> deleteNight(String nightId);

  /// Deletes the sounds, audio and report of every night. A recording that is
  /// running stops first.
  Future<void> deleteAll();
}
