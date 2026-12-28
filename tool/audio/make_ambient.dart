import 'dart:io';
import 'dart:typed_data';

import 'ambient_loops.dart';

/// Extra sound at each end of a file, taken from the other end of the loop.
///
/// Decoders may drop or add a few samples at the ends of a file. The player
/// starts inside the first part and repeats a whole loop from there, so those
/// samples are never heard. `LoopSource.kt` expects this length.
const int _paddingFrames = sampleRate ~/ 4;

/// Writes assets/audio/ambient/ again. Needs ffmpeg with libvorbis:
///
///     dart run tool/audio/make_ambient.dart
Future<void> main() async {
  final work = await Directory.systemTemp.createTemp('ambient');
  try {
    for (final (name, loop) in [
      ('rain', makeRain()),
      ('fireplace', makeFireplace()),
    ]) {
      final wav = File('${work.path}/$name.wav');
      await wav.writeAsBytes(_wav(loop));
      final result = await Process.run('ffmpeg', [
        ...['-hide_banner', '-loglevel', 'error', '-y', '-i', wav.path],
        ...['-c:a', 'libvorbis', '-q:a', '4', '-map_metadata', '-1'],
        ...['-fflags', '+bitexact', '-flags:a', '+bitexact'],
        'assets/audio/ambient/$name.ogg',
      ]);
      if (result.exitCode != 0) {
        stderr.write(result.stderr);
        exitCode = 1;
        return;
      }
      stdout.writeln(
        '$name: loudness ${loop.loudness.toStringAsFixed(3)}, '
        'peak ${loop.peak.toStringAsFixed(3)}',
      );
    }
  } finally {
    await work.delete(recursive: true);
  }
}

Uint8List _wav(StereoLoop loop) {
  const header = 44;
  const frameBytes = 4;
  final frames = loop.frames + 2 * _paddingFrames;
  final data = ByteData(header + frames * frameBytes);
  void text(int at, String text) {
    for (final (index, unit) in text.codeUnits.indexed) {
      data.setUint8(at + index, unit);
    }
  }

  text(0, 'RIFF');
  data.setUint32(4, data.lengthInBytes - 8, Endian.little);
  text(8, 'WAVEfmt ');
  data
    ..setUint32(16, 16, Endian.little)
    ..setUint16(20, 1, Endian.little)
    ..setUint16(22, 2, Endian.little)
    ..setUint32(24, sampleRate, Endian.little)
    ..setUint32(28, sampleRate * frameBytes, Endian.little)
    ..setUint16(32, frameBytes, Endian.little)
    ..setUint16(34, 16, Endian.little);
  text(36, 'data');
  data.setUint32(40, frames * frameBytes, Endian.little);
  for (var i = 0; i < frames; i++) {
    final from = (i - _paddingFrames) % loop.frames;
    final at = header + i * frameBytes;
    data
      ..setInt16(at, (loop.left[from] * 32767).round(), Endian.little)
      ..setInt16(at + 2, (loop.right[from] * 32767).round(), Endian.little);
  }
  return data.buffer.asUint8List();
}
