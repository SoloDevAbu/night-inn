import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/game/effects/game_cue.dart';

import '../../../tool/audio/effect_sounds.dart';

void main() {
  test('every sound of the game is made, and nothing else', () {
    final files = {
      for (final file in Directory('assets/audio/effects').listSync())
        file.path.replaceAll(r'\', '/'),
    };
    expect(files, {for (final cue in GameCue.values) cue.asset});
    expect(files, {
      for (final name in effectSounds.keys) 'assets/audio/effects/$name.wav',
    });
  });

  for (final MapEntry(key: name, value: make) in effectSounds.entries) {
    group(name, () {
      final samples = make();

      test('has the file that the code makes', () {
        final file = File('assets/audio/effects/$name.wav').readAsBytesSync();
        final made = effectWav(samples);
        expect(file.length, made.length);
        expect(file.sublist(0, 44), made.sublist(0, 44));
        final inFile = Int16List.sublistView(file, 44);
        final inCode = Int16List.sublistView(made, 44);
        for (var i = 0; i < inCode.length; i++) {
          // Another processor may round the last digit of a sine differently.
          expect(inFile[i], closeTo(inCode[i], 1), reason: 'sample $i');
        }
      });

      test('is short, soft, and starts and ends in silence', () {
        final peak = samples.fold<double>(0, (most, x) => max(most, x.abs()));
        expect(peak, inInclusiveRange(0.1, effectCeiling));
        expect(samples.length / effectSampleRate, lessThanOrEqualTo(1.5));
        expect(samples.first, 0);
        expect(samples.last, 0);
      });
    });
  }
}
