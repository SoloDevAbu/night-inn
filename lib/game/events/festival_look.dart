/// What moves through the air during a festival. The rest of its look is art:
/// `<id>_garland`, `<id>_garland_lights`, `<id>_yard_left`, `<id>_yard_right`
/// and, for some, `<id>_ground` in assets/sprites/festivals.json.
sealed class FestiveAir {
  const new();

  /// By the id of the festival, see assets/content/events/events.json.
  static const Map<String, FestiveAir> of = {
    'secret_admirers': Drift(count: 5, fall: -7, wind: 0, sway: 4),
    'blossom_moon': Drift(count: 14, fall: 9, wind: 7, sway: 5),
    'firefly_nights': Fireflies(),
    'falling_stars': FallingStars(),
    'pumpkin_parade': Drift(count: 9, fall: 14, wind: 10, sway: 7),
    'long_night_fair': Drift(count: 24, fall: 12, wind: 3, sway: 3),
  };
}

/// Many small things that float along, such as snow or petals. They look like
/// `<id>_drift`.
final class Drift extends FestiveAir {
  const new({
    required this.count,
    required this.fall,
    required this.wind,
    required this.sway,
  });

  /// How many there are in a square of `FestiveAirLayer.square` art pixels.
  final int count;

  /// Art pixels a second, down and to the right.
  final double fall;
  final double wind;

  /// How far they swing to each side.
  final double sway;
}

/// Lights that wander over the grass and through the inn after dark.
final class Fireflies extends FestiveAir {
  const new();
}

/// A few of them in the sky at any time after dark.
final class FallingStars extends FestiveAir {
  const new();
}
