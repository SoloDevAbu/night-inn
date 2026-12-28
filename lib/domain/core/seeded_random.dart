/// Random numbers that depend only on the seed.
///
/// `Random(seed)` from dart:math may change between Dart versions. This one
/// cannot, so a night that is worked out again after a crash or an app update
/// gives the same guests and monsters.
final class SeededRandom {
  new(int seed) : _state = seed & _mask;

  /// Mixes several numbers into one seed, such as the inn, the night and what
  /// the numbers are for. The order of [parts] matters.
  factory from(Iterable<int> parts) {
    var hash = 0x811C9DC5;
    for (final part in parts) {
      for (var shift = 0; shift < 64; shift += 8) {
        hash = ((hash ^ ((part >> shift) & 0xFF)) * 0x01000193) & _mask;
      }
    }
    return SeededRandom(hash);
  }

  static const _mask = 0xFFFFFFFF;

  int _state;

  /// A whole number from 0 up to, but not including, [max], which is at most
  /// 2^31. A larger one would overflow.
  int nextInt(int max) {
    RangeError.checkValueInInterval(max, 1, 1 << 31, 'max');
    return (_next() * max) >> 32;
  }

  /// True [percent] times out of 100.
  bool chance(int percent) => nextInt(100) < percent;

  /// Picks an item, where an item of weight 2 comes up twice as often as one of
  /// weight 1. Returns null when nothing has a positive weight.
  T? pickWeighted<T extends Object>(
    Iterable<T> items,
    int Function(T item) weightOf,
  ) {
    final weighted = [
      for (final item in items)
        if (weightOf(item) case final weight when weight > 0) (item, weight),
    ];
    if (weighted.isEmpty) return null;
    var roll = nextInt(weighted.fold(0, (total, entry) => total + entry.$2));
    for (final (item, weight) in weighted) {
      if (roll < weight) return item;
      roll -= weight;
    }
    throw StateError('The roll is always below the total weight');
  }

  /// The mulberry32 generator.
  int _next() {
    _state = (_state + 0x6D2B79F5) & _mask;
    var t = _state;
    t = ((t ^ (t >> 15)) * (t | 1)) & _mask;
    t ^= (t + (((t ^ (t >> 7)) * (t | 61)) & _mask)) & _mask;
    return (t ^ (t >> 14)) & _mask;
  }
}
