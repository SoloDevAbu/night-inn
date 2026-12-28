import 'dart:typed_data';

import 'package:flutter/foundation.dart' show immutable;
import 'package:ni_media/src/messages.g.dart';

/// A sound file that starts at a moment in the video.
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
  /// Encodes [frames] to an MP4. Each frame holds RGBA bytes, row by row. The
  /// next frame is asked for once the last one is encoded, so frames should be
  /// drawn on demand. An error in [frames] ends the export and is thrown.
  Future<ExportResult> exportVideo(
    VideoFormat format,
    Stream<Uint8List> frames, {
    List<AudioCue> audio = const [],
  });

  /// Ends the running video with [ExportProblem.cancelled] and deletes it.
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
      format.width.isOdd ||
      format.height.isOdd ||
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
