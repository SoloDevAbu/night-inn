/// How strongly the phone ticks with a cue.
enum CueTouch { none, light, medium }

/// The moments that can be heard, from the least to the most special. If two
/// come at once, the more special one wins.
///
/// Monsters are not among them. They only come at night, when the inn must be
/// silent.
enum GameCue {
  tap(touch: CueTouch.light),
  switchOff(file: 'switch_off', touch: CueTouch.light),
  switchOn(file: 'switch_on', touch: CueTouch.light),

  /// Coins came in.
  coins,

  /// A decoration was bought or found its place.
  place(touch: CueTouch.light),
  repair(touch: CueTouch.medium),
  upgrade(touch: CueTouch.medium),

  /// A new area is open.
  area(touch: CueTouch.medium),

  /// Guests have arrived.
  bell;

  new({this._file, this.touch = CueTouch.none});

  final String? _file;
  final CueTouch touch;

  /// Whether it only answers a finger. These never hold back another cue.
  bool get isTouch => index <= switchOn.index;

  /// Made by tool/audio/make_effects.dart.
  String get asset => 'assets/audio/effects/${_file ?? name}.wav';
}
