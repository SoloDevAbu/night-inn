import 'dart:io';

import 'effect_sounds.dart';

/// Writes assets/audio/effects/ again:
///
///     dart run tool/audio/make_effects.dart
void main() {
  for (final MapEntry(key: name, value: make) in effectSounds.entries) {
    final wav = effectWav(make());
    File('assets/audio/effects/$name.wav').writeAsBytesSync(wav);
    stdout.writeln('$name: ${wav.length} bytes');
  }
}
