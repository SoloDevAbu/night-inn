import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show immutable;
import 'package:ni_media/src/messages.g.dart';

/// A sound file that starts at a moment in the video. It has the format that
/// `NightSound.clipPath` in ni_night describes.
@immutable
class AudioCue {
  const new({required this.path, this.start = Duration.zero});

  final String path;
  final Duration start;
}

sealed class ExportResult {
  const new();
}

final class ExportedFile extends ExportResult {
  const new({required this.path, required this.mimeType});

  /// A file in the app's private storage.
  final String path;
  final String mimeType;
}

final class ExportFailed extends ExportResult {
  const new(this.problem);

  final ExportProblem problem;
}

/// Turns the morning reveal into a file that the user can share.
abstract interface class RevealExporter {
  /// Encodes [frames] to an MP4. Each frame holds RGBA bytes, row by row, at
  /// the size before scaling. The next frame is asked for once the last one is
  /// encoded, so frames should be drawn on demand. An error in [frames] ends
  /// the export and is thrown.
  Future<ExportResult> exportVideo(
    VideoFormat format,
    Stream<Uint8List> frames, {
    List<AudioCue> audio = const [],
  });

  /// Ends the running video with [ExportProblem.cancelled] and deletes it,
  /// without waiting for the next frame.
  Future<void> cancelVideo();

  Future<ExportResult> exportImage(Uint8List png);

  /// Opens the system share sheet. Returns false if the file is gone.
  Future<bool> share(ExportedFile file);

  /// Deletes every exported file from the app's storage.
  Future<void> deleteExports();
}

/// Refuses a format that no encoder could use.
void checkFormat(VideoFormat format) {
  if (format.width <= 0 ||
      format.height <= 0 ||
      format.scale <= 0 ||
      (format.width * format.scale).isOdd ||
      (format.height * format.scale).isOdd ||
      format.framesPerSecond <= 0) {
    throw ArgumentError.value(format, 'format', 'Needs even, positive sizes');
  }
}

/// Refuses a frame that does not fill the video.
void checkFrame(VideoFormat format, Uint8List frame) {
  final expected = format.width * format.height * 4;
  if (frame.length != expected) {
    throw ArgumentError.value(
      frame.length,
      'frame.length',
      'Needs $expected bytes',
    );
  }
}

/// Gives [frames] to [add] one by one. Returns what ended them early, or null
/// if all were added. [cancelled] ends the wait for a frame that never comes.
Future<ExportProblem?> addFrames(
  VideoFormat format,
  Stream<Uint8List> frames,
  Future<void> cancelled,
  Future<ExportProblem?> Function(Uint8List frame) add,
) async {
  var isCancelled = false;
  final stop = cancelled.then((_) {
    isCancelled = true;
    return false;
  });
  final iterator = StreamIterator(frames);
  try {
    while (await Future.any([stop, iterator.moveNext()])) {
      checkFrame(format, iterator.current);
      final problem = await add(iterator.current);
      if (isCancelled) break;
      if (problem != null) return problem;
    }
    return isCancelled ? ExportProblem.cancelled : null;
  } finally {
    // Not awaited: a generator that is stuck in an await never answers.
    unawaited(iterator.cancel());
  }
}
