import 'dart:typed_data';

import 'package:ni_media/src/messages.g.dart';
import 'package:ni_media/src/reveal_exporter.dart';

/// The phone's own encoder.
class NativeRevealExporter implements RevealExporter {
  new([MediaHostApi? host]) : _host = host ?? MediaHostApi();

  final MediaHostApi _host;

  /// Stays true after a cancel until the old frames stop, so that they cannot
  /// end up in the next video.
  bool _isExporting = false;

  @override
  Future<ExportResult> exportVideo(
    VideoFormat format,
    Stream<Uint8List> frames, {
    List<AudioCue> audio = const [],
  }) async {
    checkFormat(format);
    if (_isExporting) return const ExportFailed(ExportProblem.busy);
    _isExporting = true;
    var isOpen = false;
    try {
      final problem = await _host.beginVideo(format, [
        for (final cue in audio)
          CueMessage(path: cue.path, startMs: cue.start.inMilliseconds),
      ]);
      if (problem != null) return ExportFailed(problem);
      isOpen = true;
      await for (final frame in frames) {
        checkFrame(format, frame);
        final problem = await _host.addFrame(frame);
        if (problem != null) {
          isOpen = false;
          return ExportFailed(problem);
        }
      }
      final result = _result(await _host.finishVideo());
      isOpen = false;
      return result;
    } finally {
      try {
        // Something was thrown, so the half-made file must go.
        if (isOpen) await _host.cancelVideo();
      } finally {
        _isExporting = false;
      }
    }
  }

  @override
  Future<void> cancelVideo() => _host.cancelVideo();

  @override
  Future<ExportResult> exportImage(Uint8List png) async =>
      _result(await _host.exportImage(png));

  @override
  Future<bool> share(ExportedFile file) =>
      _host.share(file.path, file.mimeType);

  @override
  Future<void> deleteExports() => _host.deleteExports();

  ExportResult _result(ExportMessage message) {
    if (message case ExportMessage(:final path?, :final mimeType?)) {
      return ExportedFile(path: path, mimeType: mimeType);
    }
    return ExportFailed(message.problem ?? ExportProblem.failed);
  }
}
