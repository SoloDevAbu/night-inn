import 'dart:math';
import 'dart:typed_data';

/// Makes the short sounds of the game from sine waves and random numbers, so
/// nobody else's recording is in the app.
///
/// All notes are from one scale (C, D, E, G, A), so two sounds at once are
/// still in tune. Everything is soft: people play this in bed.
const effectSampleRate = 22050;

/// By the name of the file in assets/audio/effects/.
final Map<String, Float64List Function()> effectSounds = {
  'tap': _tap,
  'switch_on': () => _switch(_e5, _g5),
  'switch_off': () => _switch(_g5, _e5),
  'coins': _coins,
  'place': _place,
  'repair': _repair,
  'upgrade': _upgrade,
  'area': _area,
  'bell': _bell,
};

/// The highest peak of any effect.
const effectCeiling = 0.5;

const _c5 = 523.25;
const _e5 = 659.26;
const _g5 = 783.99;
const _a5 = 880.0;
const _c6 = 1046.5;
const _e6 = 1318.51;
const _g6 = 1567.98;

Float64List _tap() => (_Sound(
  0.05,
)..note(at: 0, frequency: _e5, decay: 0.009, level: 1)).finish(peak: 0.16);

Float64List _switch(double first, double second) =>
    (_Sound(0.12)
          ..note(at: 0, frequency: first, decay: 0.014, level: 0.8)
          ..note(at: 0.045, frequency: second, decay: 0.018, level: 1))
        .finish(peak: 0.18);

Float64List _coins() =>
    (_Sound(0.4)
          ..note(at: 0, frequency: _a5, decay: 0.03, level: 0.7)
          ..note(at: 0.06, frequency: _e6, decay: 0.09, level: 1))
        .finish(peak: 0.22);

/// Something wooden is put down.
Float64List _place() =>
    (_Sound(0.2)
          ..thump(at: 0, from: 210, to: 95, decay: 0.035, level: 1)
          ..knock(at: 0, pitch: 900, decay: 0.006, level: 0.35))
        .finish(peak: 0.4);

/// Two blows of a hammer, and it is as good as new.
Float64List _repair() =>
    (_Sound(0.75)
          ..knock(at: 0, pitch: 620, decay: 0.012, level: 1)
          ..thump(at: 0, from: 240, to: 130, decay: 0.03, level: 0.7)
          ..knock(at: 0.17, pitch: 700, decay: 0.012, level: 1)
          ..thump(at: 0.17, from: 260, to: 140, decay: 0.03, level: 0.7)
          ..note(at: 0.34, frequency: _g5, decay: 0.05, level: 0.35)
          ..note(at: 0.41, frequency: _c6, decay: 0.09, level: 0.45))
        .finish(peak: 0.34);

Float64List _upgrade() {
  final sound = _Sound(0.9);
  for (final (index, note) in [_c5, _e5, _g5, _c6].indexed) {
    sound.note(at: index * 0.085, frequency: note, decay: 0.08, level: 0.8);
  }
  return (sound..note(at: 0.34, frequency: _e6, decay: 0.16, level: 0.6))
      .finish(peak: 0.28);
}

/// An old door opens, and there is a new room behind it.
Float64List _area() {
  final sound = _Sound(1.5)..creak(at: 0, seconds: 0.42, level: 0.5);
  for (final (index, note) in [_c5, _g5, _c6, _e6].indexed) {
    sound.note(
      at: 0.46 + index * 0.09,
      frequency: note,
      decay: 0.2,
      level: 0.6,
    );
  }
  return sound.finish(peak: 0.32);
}

/// The bell on the desk of the inn, rung twice by someone who can wait.
Float64List _bell() =>
    (_Sound(1.3)
          ..ding(at: 0, frequency: _g6, decay: 0.2, level: 0.7)
          ..ding(at: 0.19, frequency: _g6, decay: 0.3, level: 1))
        .finish(peak: 0.2);

class _Sound {
  new(double seconds)
    : _samples = Float64List((seconds * effectSampleRate).round());

  final Float64List _samples;
  final Random _random = Random(41);

  /// Adds [wave], which gets the seconds since the start, and dies away.
  void _add(
    double at,
    double decay,
    double level,
    double Function(double time) wave,
  ) {
    // Short enough to feel instant, long enough not to click.
    const attack = 0.0025;
    final start = (at * effectSampleRate).round();
    for (var i = start; i < _samples.length; i++) {
      final time = (i - start) / effectSampleRate;
      _samples[i] +=
          level * wave(time) * exp(-time / decay) * min(1, time / attack);
    }
  }

  /// A round tone, like a small music box.
  void note({
    required double at,
    required double frequency,
    required double decay,
    required double level,
  }) => _add(at, decay, level, (time) {
    final phase = 2 * pi * frequency * time;
    // The first parts of a triangle wave, which old game consoles had too.
    return sin(phase) - sin(3 * phase) / 9 + sin(5 * phase) / 25;
  });

  void thump({
    required double at,
    required double from,
    required double to,
    required double decay,
    required double level,
  }) => _add(at, decay, level, (time) {
    // The pitch falls to [to] within two decays.
    final fall = decay / 2;
    final turns = to * time + (from - to) * fall * (1 - exp(-time / fall));
    return sin(2 * pi * turns);
  });

  /// Wood on wood: a dull tone with a little noise.
  void knock({
    required double at,
    required double pitch,
    required double decay,
    required double level,
  }) {
    var noise = 0.0;
    _add(at, decay, level, (time) {
      noise += 0.35 * (_random.nextDouble() * 2 - 1 - noise);
      return 0.7 * sin(2 * pi * pitch * time) + noise;
    });
  }

  void ding({
    required double at,
    required double frequency,
    required double decay,
    required double level,
  }) {
    // The tones of a struck metal cup. The higher, the shorter.
    for (final (ratio, part) in [(1.0, 1.0), (2.0, 0.25), (2.76, 0.14)]) {
      _add(
        at,
        decay / ratio,
        level * part,
        (time) => sin(2 * pi * frequency * ratio * time),
      );
    }
  }

  /// Wood that sticks and slips, faster and faster, and then comes to rest.
  void creak({
    required double at,
    required double seconds,
    required double level,
  }) {
    var next = 0.0;
    while (next < seconds) {
      final along = next / seconds;
      _add(
        at + next,
        0.004,
        level * sin(pi * along) * (0.7 + 0.3 * _random.nextDouble()),
        (time) => sin(2 * pi * (420 + 260 * along) * time),
      );
      next += 1 / (38 + 70 * along + 8 * _random.nextDouble());
    }
  }

  /// Sets the highest peak to [peak], and ends in silence.
  Float64List finish({required double peak}) {
    final highest = _samples.fold<double>(0, (most, x) => max(most, x.abs()));
    const fade = effectSampleRate ~/ 100;
    for (var i = 0; i < _samples.length; i++) {
      _samples[i] *= peak / highest * min(1, (_samples.length - 1 - i) / fade);
    }
    return _samples;
  }
}

/// One channel with 16 bits, which Android reads without a decoder.
Uint8List effectWav(Float64List samples) {
  const header = 44;
  final data = ByteData(header + samples.length * 2);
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
    ..setUint16(22, 1, Endian.little)
    ..setUint32(24, effectSampleRate, Endian.little)
    ..setUint32(28, effectSampleRate * 2, Endian.little)
    ..setUint16(32, 2, Endian.little)
    ..setUint16(34, 16, Endian.little);
  text(36, 'data');
  data.setUint32(40, samples.length * 2, Endian.little);
  for (final (index, sample) in samples.indexed) {
    data.setInt16(header + index * 2, (sample * 32767).round(), Endian.little);
  }
  return data.buffer.asUint8List();
}
