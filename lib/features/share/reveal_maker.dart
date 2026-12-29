import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ni_media/ni_media.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/share/reveal.dart';
import 'package:night_inn/features/share/reveal_stage.dart';

/// How the frames of a video are drawn. Tests replace it, because drawing takes
/// real time.
final revealFramesProvider =
    Provider<Stream<Uint8List> Function(RevealStage stage)>((_) => drawFrames);

final revealMakerProvider = Provider<RevealMaker>(
  (ref) => RevealMaker(
    ref.watch(revealExporterProvider),
    ref.watch(revealFramesProvider),
  ),
);

/// Makes the files that are shared.
class RevealMaker {
  const new(this._exporter, this._draw);

  final RevealExporter _exporter;
  final Stream<Uint8List> Function(RevealStage stage) _draw;

  /// How big an art pixel is, from 1080 by 1920 down to what every phone can
  /// encode.
  static const _scales = [6, 4, 2];

  /// [clipPath] is the recording of what [reveal] says that the user said.
  /// [onProgress] gets how much is done, from 0 to 1. [isCancelled] is asked
  /// whenever no video is open that [RevealExporter.cancelVideo] could end.
  Future<ExportResult> video(
    Reveal reveal,
    RevealArt art, {
    String? clipPath,
    void Function(double done)? onProgress,
    bool Function()? isCancelled,
  }) async {
    final stage = await RevealStage.film(reveal, art);
    try {
      late ExportResult result;
      for (final scale in _scales) {
        if (isCancelled?.call() ?? false) {
          return const ExportFailed(ExportProblem.cancelled);
        }
        var drawn = 0;
        result = await _exporter.exportVideo(
          VideoFormat(
            width: RevealStage.width,
            height: RevealStage.height,
            scale: scale,
            framesPerSecond: RevealStage.framesPerSecond,
          ),
          _draw(stage).map((frame) {
            onProgress?.call(++drawn / stage.frames);
            return frame;
          }),
          audio: [
            if ((stage.talkStart, clipPath) case (final start?, final path?))
              AudioCue(path: path, start: start),
          ],
        );
        // It says so before it takes the first frame.
        if (result case ExportFailed(
          problem: ExportProblem.encoderUnavailable,
        )) {
          continue;
        }
        break;
      }
      return result;
    } finally {
      stage.dispose();
    }
  }

  Future<ExportResult> image(Reveal reveal, RevealArt art) async {
    final stage = await RevealStage.still(reveal, art);
    try {
      final image = await _paint(stage, _scales.first);
      try {
        final png = await image.toByteData(format: ImageByteFormat.png);
        return await _exporter.exportImage(Uint8List.sublistView(png!));
      } finally {
        image.dispose();
      }
    } finally {
      stage.dispose();
    }
  }
}

/// Every frame of [stage] from the current one on, as RGBA bytes.
Stream<Uint8List> drawFrames(RevealStage stage) async* {
  for (var i = stage.frame; i < stage.frames; i++) {
    final image = await _paint(stage, 1);
    final ByteData? bytes;
    try {
      bytes = await image.toByteData();
    } finally {
      image.dispose();
    }
    yield Uint8List.sublistView(bytes!);
    stage.advance();
  }
}

Future<Image> _paint(RevealStage stage, int scale) async {
  final recorder = PictureRecorder();
  stage.render(Canvas(recorder)..scale(scale.toDouble()));
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(
      RevealStage.width * scale,
      RevealStage.height * scale,
    );
  } finally {
    picture.dispose();
  }
}
