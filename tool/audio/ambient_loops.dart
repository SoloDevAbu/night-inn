import 'dart:math';
import 'dart:typed_data';

/// Makes the rain and fireplace loops from random numbers alone, so nobody
/// else's recording is in the app.
///
/// Everything happens on a ring: filters run around it until they settle, and
/// a drop near the end rings on at the start. So the end of a loop flows into
/// its start without a seam to hide.
const sampleRate = 32000;

/// One loop in stereo, with samples from -1 to 1.
class StereoLoop {
  new(int frames) : left = Float64List(frames), right = Float64List(frames);

  final Float64List left;
  final Float64List right;

  int get frames => left.length;

  double get peak {
    var peak = 0.0;
    for (var i = 0; i < frames; i++) {
      peak = max(peak, max(left[i].abs(), right[i].abs()));
    }
    return peak;
  }

  double get loudness {
    var sum = 0.0;
    for (var i = 0; i < frames; i++) {
      sum += left[i] * left[i] + right[i] * right[i];
    }
    return sqrt(sum / (2 * frames));
  }

  /// Adds the same sound to both ears, [pan] from -1 (left) to 1 (right).
  void _add(int frame, double value, double pan) {
    final at = frame % frames;
    left[at] += value * sqrt((1 - pan) / 2);
    right[at] += value * sqrt((1 + pan) / 2);
  }

  /// Sets the loudness, then rounds off peaks so that none passes [ceiling].
  void _master({required double loudness, required double ceiling}) {
    final gain = loudness / this.loudness;
    for (final side in [left, right]) {
      for (var i = 0; i < frames; i++) {
        final x = side[i] * gain / ceiling;
        // tanh, which leaves quiet samples as they are.
        side[i] = ceiling * (1 - 2 / (exp(2 * x) + 1));
      }
    }
  }
}

/// The highest peak of a loop. Rain and fire at full volume then add up to
/// less than 1, so the mix never clips.
const ceiling = 0.45;

/// Steady rain on a roof, with single drops close by.
StereoLoop makeRain({int seconds = 32, int seed = 11}) {
  final random = Random(seed);
  final loop = StereoLoop(seconds * sampleRate);
  final swell = _swell(loop.frames, const [(3, 0.1), (7, 0.06), (11, 0.04)]);

  // Mostly the same in both ears, with enough difference to feel wide.
  final middle = _rainBed(random, loop.frames);
  for (final side in [loop.left, loop.right]) {
    final own = _rainBed(random, loop.frames);
    final roof = _Filter.lowPass(220).around(_noise(random, loop.frames));
    for (var i = 0; i < loop.frames; i++) {
      side[i] = (middle[i] * 0.6 + own[i] * 0.8 + roof[i] * 0.9) * swell[i];
    }
  }

  // Countless small drops far away, and a few on the window sill.
  for (var i = 0; i < seconds * 110; i++) {
    _ping(
      loop,
      at: random.nextInt(loop.frames),
      frequency: 1300 + 3400 * random.nextDouble(),
      decay: 0.002 + 0.004 * random.nextDouble(),
      level: 0.5 * pow(random.nextDouble(), 3),
      pan: random.nextDouble() * 1.6 - 0.8,
    );
  }
  for (var i = 0; i < seconds * 3; i++) {
    _ping(
      loop,
      at: random.nextInt(loop.frames),
      frequency: 520 + 600 * random.nextDouble(),
      decay: 0.012 + 0.012 * random.nextDouble(),
      level: 0.12 + 0.3 * pow(random.nextDouble(), 2),
      pan: random.nextDouble() * 1.4 - 0.7,
      rise: 0.25,
    );
  }
  return loop.._master(loudness: 0.07, ceiling: ceiling);
}

/// A low fire that breathes, crackles and now and then pops.
StereoLoop makeFireplace({int seconds = 48, int seed = 23}) {
  final random = Random(seed);
  final loop = StereoLoop(seconds * sampleRate);
  final flicker = _flicker(random, loop.frames, 2.5);
  final flutter = _flicker(random, loop.frames, 9);

  for (final side in [loop.left, loop.right]) {
    final rumble = _Filter.lowPass(130).around(_noise(random, loop.frames));
    final breath = _Filter.highPass(260)
        .around(_Filter.lowPass(900).around(_noise(random, loop.frames)));
    final hiss = _Filter.highPass(2600).around(_noise(random, loop.frames));
    for (var i = 0; i < loop.frames; i++) {
      side[i] =
          rumble[i] * 0.8 * flicker[i] +
          breath[i] * 0.34 * flicker[i] * flutter[i] +
          hiss[i] * 0.012 * flutter[i];
    }
  }

  // Crackles come in bursts, as when a piece of bark lets go.
  for (var i = 0; i < seconds * 5 ~/ 2; i++) {
    var at = random.nextInt(loop.frames);
    final pan = random.nextDouble() * 1.2 - 0.6;
    final strength = 0.15 + 0.85 * pow(random.nextDouble(), 2.5);
    for (var left = 1 + random.nextInt(8); left > 0; left--) {
      _crackle(
        random,
        loop,
        at: at,
        decay: 0.0006 + 0.0022 * random.nextDouble(),
        level: 1.1 * strength * (0.3 + 0.7 * random.nextDouble()),
        pan: pan,
      );
      at += (sampleRate * (0.004 + 0.045 * random.nextDouble())).round();
    }
  }
  // Spread out, because two pops in a row could wake somebody.
  const spacing = 6 * sampleRate;
  for (var i = 0; i < seconds ~/ 6; i++) {
    final at = i * spacing + random.nextInt(spacing ~/ 2);
    final pan = random.nextDouble() - 0.5;
    _ping(
      loop,
      at: at,
      frequency: 240 + 260 * random.nextDouble(),
      decay: 0.014 + 0.012 * random.nextDouble(),
      level: 0.7,
      pan: pan,
    );
    _crackle(random, loop, at: at, decay: 0.003, level: 0.9, pan: pan);
  }
  return loop.._master(loudness: 0.06, ceiling: ceiling);
}

Float64List _rainBed(Random random, int frames) =>
    _Filter.highPass(350)
        .around(_Filter.lowPass(3800, q: 0.5).around(_noise(random, frames)));

Float64List _noise(Random random, int frames) {
  final noise = Float64List(frames);
  for (var i = 0; i < frames; i++) {
    noise[i] = random.nextDouble() * 2 - 1;
  }
  return noise;
}

/// Slow waves around 1. Whole waves fit the loop, so they meet at the seam.
Float64List _swell(int frames, List<(int, double)> waves) {
  final swell = Float64List(frames);
  for (var i = 0; i < frames; i++) {
    var value = 1.0;
    for (final (count, depth) in waves) {
      value += depth * sin(2 * pi * count * i / frames + count);
    }
    swell[i] = value;
  }
  return swell;
}

/// An uneven flicker between about 0.4 and 1.6, up to [rate] times a second.
Float64List _flicker(Random random, int frames, double rate) {
  final slow = _Filter.lowPass(rate).around(_noise(random, frames));
  var sum = 0.0;
  for (final value in slow) {
    sum += value * value;
  }
  final spread = sqrt(sum / frames);
  for (var i = 0; i < frames; i++) {
    slow[i] = 1 + 0.3 * (slow[i] / spread).clamp(-2.0, 2.0);
  }
  return slow;
}

/// A drop: a tone that dies away, and rises by [rise] while it does.
void _ping(
  StereoLoop loop, {
  required int at,
  required double frequency,
  required double decay,
  required num level,
  required double pan,
  double rise = 0,
}) {
  final length = (decay * 7 * sampleRate).round();
  const attack = 0.0006 * sampleRate;
  var phase = 0.0;
  for (var i = 0; i < length; i++) {
    final time = i / sampleRate;
    phase += 2 * pi * frequency * (1 + rise * i / length) / sampleRate;
    final shape = exp(-time / decay) * min(1, i / attack);
    loop._add(at + i, level * shape * sin(phase), pan);
  }
}

/// A click of noise, too short to have a pitch.
void _crackle(
  Random random,
  StereoLoop loop, {
  required int at,
  required double decay,
  required double level,
  required double pan,
}) {
  // Without the very top, which would sound sharp in the dark.
  final filter = _Filter.lowPass(2200 + 3000 * random.nextDouble(), q: 1.2);
  final length = (decay * 8 * sampleRate).round();
  for (var i = 0; i < length; i++) {
    final noise = random.nextDouble() * 2 - 1;
    final shape = exp(-i / sampleRate / decay);
    loop._add(at + i, level * filter.next(noise * shape), pan);
  }
}

/// A second-order filter, from Robert Bristow-Johnson's public formulas.
class _Filter {
  new lowPass(double frequency, {double q = sqrt1_2})
    : this._(frequency, q, high: false);
  new highPass(double frequency, {double q = sqrt1_2})
    : this._(frequency, q, high: true);

  new _(double frequency, double q, {required bool high}) {
    final angle = 2 * pi * frequency / sampleRate;
    final alpha = sin(angle) / (2 * q);
    final a0 = 1 + alpha;
    final edge = high ? 1 + cos(angle) : 1 - cos(angle);
    _b0 = edge / 2 / a0;
    _b1 = (high ? -edge : edge) / a0;
    _a1 = -2 * cos(angle) / a0;
    _a2 = (1 - alpha) / a0;
  }

  late final double _b0;
  late final double _b1;
  late final double _a1;
  late final double _a2;
  double _x1 = 0;
  double _x2 = 0;
  double _y1 = 0;
  double _y2 = 0;

  double next(double x) {
    final y = _b0 * (x + _x2) + _b1 * _x1 - _a1 * _y1 - _a2 * _y2;
    _x2 = _x1;
    _x1 = x;
    _y2 = _y1;
    _y1 = y;
    return y;
  }

  /// Filters a ring. The first round only settles the filter, so the second
  /// starts exactly as it ends.
  Float64List around(Float64List input) {
    input.forEach(next);
    final output = Float64List(input.length);
    for (var i = 0; i < input.length; i++) {
      output[i] = next(input[i]);
    }
    return output;
  }
}
