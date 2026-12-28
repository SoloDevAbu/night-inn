import 'dart:async';
import 'dart:typed_data';

import 'package:ni_media/src/messages.g.dart';
import 'package:ni_media/src/reveal_exporter.dart';

/// Encodes nothing. It counts frames and pretends to write files.
class FakeRevealExporter implements RevealExporter {
  /// Set to make every export fail for this reason.
  ExportProblem? problem;

  /// Paths of the files that exist now.
  final Set<String> files = {};

  /// Paths of the files that were shared, oldest first.
  final List<String> shared = [];

  /// How many frames the last video got.
  int frameCount = 0;

  /// The sounds that the last video got.
  List<AudioCue> audio = const [];

  Completer<void>? _cancel;
  int _nextId = 1;

  @override
  Future<ExportResult> exportVideo(
    VideoFormat format,
    Stream<Uint8List> frames, {
    List<AudioCue> audio = const [],
  }) async {
    checkFormat(format);
    if (_cancel != null) return const ExportFailed(ExportProblem.busy);
    if (problem case final problem?) return ExportFailed(problem);
    final cancel = _cancel = Completer<void>();
    frameCount = 0;
    this.audio = audio;
    try {
      final problem = await addFrames(format, frames, cancel.future, (_) async {
        frameCount++;
        return null;
      });
      if (problem != null) return ExportFailed(problem);
      return _save('mp4', 'video/mp4');
    } finally {
      _cancel = null;
    }
  }

  @override
  Future<void> cancelVideo() async {
    if (_cancel case final cancel? when !cancel.isCompleted) cancel.complete();
  }

  @override
  Future<ExportResult> exportImage(Uint8List png) async {
    if (problem case final problem?) return ExportFailed(problem);
    return _save('png', 'image/png');
  }

  @override
  Future<bool> share(ExportedFile file) async {
    if (!files.contains(file.path)) return false;
    shared.add(file.path);
    return true;
  }

  @override
  Future<void> deleteExports() async => files.clear();

  ExportedFile _save(String extension, String mimeType) {
    final path = '/fake/exports/reveal-${_nextId++}.$extension';
    files.add(path);
    return ExportedFile(path: path, mimeType: mimeType);
  }
}
