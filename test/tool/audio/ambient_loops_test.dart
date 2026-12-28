import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

import '../../../tool/audio/ambient_loops.dart';

void main() {
  for (final (name, make) in [
    ('rain', makeRain),
    ('fireplace', makeFireplace),
  ]) {
    group(name, () {
      final loop = make(seconds: 12);

      test('is the same every time', () {
        expect(make(seconds: 12).left, loop.left);
      });

      test('flows from its end into its start', () {
        for (final side in [loop.left, loop.right]) {
          // Compared with the usual step from one sample to the next.
          var steps = 0.0;
          for (var i = 1; i < side.length; i++) {
            steps += pow(side[i] - side[i - 1], 2);
          }
          final usual = sqrt(steps / side.length);
          expect((side.first - side.last).abs(), lessThan(usual * 5));
        }
      });

      test('leaves room to play both at full volume', () {
        expect(loop.peak, lessThan(0.5));
        expect(loop.loudness, inInclusiveRange(0.04, 0.08));
      });

      test('never swells or drops suddenly', () {
        // A sleeper would notice, so every second is about as loud as the rest.
        for (var second = 0; second < 12; second++) {
          final part = Float64List.sublistView(
            loop.left,
            second * sampleRate,
            (second + 1) * sampleRate,
          );
          final sum = part.fold<double>(0, (sum, value) => sum + value * value);
          expect(
            sqrt(sum / sampleRate) / loop.loudness,
            inInclusiveRange(0.5, 1.8),
            reason: 'second $second',
          );
        }
      });

      test('has a file with whole seconds and padding for the player', () {
        final file = File('assets/audio/ambient/$name.ogg').readAsBytesSync();
        final data = ByteData.sublistView(file);
        // The Vorbis header starts right after the first Ogg page header.
        expect(String.fromCharCodes(file, 29, 35), 'vorbis');
        expect(data.getUint8(39), 2, reason: 'channels');
        expect(data.getUint32(40, Endian.little), sampleRate);
        // The last page says how many samples the file has.
        final lastPage = file.lastIndexWhereMagic();
        final frames = data.getUint32(lastPage + 6, Endian.little);
        expect((frames - sampleRate / 2) % sampleRate, 0);
        expect(frames, greaterThan(30 * sampleRate));
      });
    });
  }
}

extension on Uint8List {
  int lastIndexWhereMagic() {
    for (var i = length - 4; i >= 0; i--) {
      if (String.fromCharCodes(this, i, i + 4) == 'OggS') return i;
    }
    throw StateError('Not an Ogg file');
  }
}
