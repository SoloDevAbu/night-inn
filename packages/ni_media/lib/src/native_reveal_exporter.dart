import 'dart:async';
import 'dart:typed_data';

import 'package:ni_media/src/messages.g.dart';
import 'package:ni_media/src/reveal_exporter.dart';

/// The phone's own encoder.
class NativeRevealExporter implements RevealExporter {
  new([MediaHostApi? host]) : _host = host ?? MediaHostApi();

  final MediaHostApi _host;

  /// Completed by [cancelVideo]. Null while no video is made.
  Completer<void>? _cancel;

  @override
  Future<ExportResult> exportVideo(
    VideoFormat format,
    Stream<Uint8List> frames, {
    List<AudioCue> audio = const [],
  }) async {
    checkFormat(format);
    if (_cancel != null) return const ExportFailed(ExportProblem.busy);
    final cancel = _cancel = Completer<void>();
    var isOpen = false;
    try {
      final refusal = await _host.beginVideo(format, [
        for (final cue in audio)
          CueMessage(path: cue.path, startMs: cue.start.inMilliseconds),
      ]);
      if (refusal != null) return ExportFailed(refusal);
      isOpen = true;
      final problem = await addFrames(
        format,
        frames,
        cancel.future,
        _host.addFrame,
      );
      if (problem != null) return ExportFailed(problem);
      final result = _result(await _host.finishVideo());
      isOpen = false;
      return result;
    } finally {
      try {
        // Also after a problem that Android reported, which is harmless.
        if (isOpen) await _host.cancelVideo();
      } finally {
        _cancel = null;
      }
    }
  }

  @override
  Future<void> cancelVideo() async {
    final cancel = _cancel;
    if (cancel == null) return;
    if (!cancel.isCompleted) cancel.complete();
    // Interrupts a frame or a finish that Android is working on.
    await _host.cancelVideo();
  }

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
