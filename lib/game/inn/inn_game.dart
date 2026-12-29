import 'package:flame/components.dart';
import 'package:flame/game.dart';
import 'package:flutter/painting.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/game/events/festival_layers.dart';
import 'package:night_inn/game/inn/day_phase.dart';
import 'package:night_inn/game/inn/inn_camera.dart';
import 'package:night_inn/game/inn/inn_crowd.dart';
import 'package:night_inn/game/inn/inn_layout.dart';
import 'package:night_inn/game/inn/inn_scene_state.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';
import 'package:night_inn/game/inn/room_layers.dart';
import 'package:night_inn/game/inn/sky_layer.dart';

/// The inn as a Flame scene. World positions are art pixels, see [InnLayout].
///
/// The engine stays paused and moves only on [tick]. Pixel art needs few
/// frames, and drawing 60 or 120 a second would drain the battery. Other
/// scenes, such as monsters, add components to [world] with a [InnLayer]
/// priority; their `update` gets the length of a tick, or 0 for a redraw.
class InnGame extends FlameGame {
  new({
    required this.sprites,
    required InnSceneState state,
    required this._phase,
    this._isStill = false,
  }) : _state = state,
       crowd = InnCrowd(seed: state.inn.seed) {
    paused = true;
    // There is nothing to pause, and resuming would start the engine.
    pauseWhenBackgrounded = false;
    _apply();
  }

  static const tickTime = Duration(milliseconds: 66);

  final InnSprites sprites;
  final InnCrowd crowd;

  InnSceneState _state;
  InnSceneState get state => _state;

  DayPhase _phase;
  DayPhase get phase => _phase;

  /// Whether the user asked for less motion, so that no ticks come.
  bool _isStill;
  bool get isStill => _isStill;

  int _ticks = 0;

  /// How long the scene has been moving.
  Duration get elapsed => tickTime * _ticks;

  final Paint _shaded = Paint()
    ..isAntiAlias = false
    ..filterQuality = FilterQuality.none;

  /// For everything that gets darker at night.
  Paint get shaded => _shaded;

  /// For drawAtlas, which takes [DayPhase.shade] as the color of each sprite. A
  /// color filter there would cost a second picture as big as the screen.
  final Paint plain = Paint()
    ..isAntiAlias = false
    ..filterQuality = FilterQuality.none;

  /// For lamps and other things that shine.
  final Paint lit = Paint()
    ..isAntiAlias = false
    ..filterQuality = FilterQuality.none;

  @override
  Future<void> onLoad() async {
    camera.viewfinder.anchor = Anchor.topLeft;
    await world.addAll([
      SkyLayer(),
      FestiveAirLayer(),
      ExteriorLayer(),
      YardLayer(),
      RoomBackLayer(),
      LightLayer(),
      GarlandLayer(),
      FireflyLayer(),
      DecorationLayer(),
      SleeperLayer(),
      BedLayer(),
      WalkerLayer(),
      RoomFrontLayer(),
      DamageLayer(),
    ]);
  }

  @override
  void onAttach() {
    super.onAttach();
    // Puts the layers in place for the first frame, because with less motion no
    // tick follows.
    update(0);
  }

  @override
  Color backgroundColor() => _phase.sky.first;

  void show(InnSceneState state, DayPhase phase, {required bool isStill}) {
    if (state == _state && phase == _phase && isStill == _isStill) return;
    _isStill = isStill;
    _state = state;
    _phase = phase;
    _apply();
    redraw();
  }

  void _apply() {
    _shaded.colorFilter = ColorFilter.mode(_phase.shade, BlendMode.modulate);
    crowd.update(_state, isNight: _phase == DayPhase.night);
    if (_isStill) crowd.settle();
  }

  /// Points the camera. The caller redraws.
  void look(InnCamera camera, double devicePixelRatio) {
    final (left, top) = camera.corner;
    final scale = camera.scale;
    this.camera.viewfinder
      ..zoom = scale / devicePixelRatio
      ..position = Vector2(left / scale, top / scale);
  }

  /// Moves everything one step.
  void tick() {
    _ticks++;
    crowd.step();
    _advance(tickTime.inMicroseconds / Duration.microsecondsPerSecond);
  }

  void redraw() => _advance(0);

  /// Without a widget, such as for a video, there is no engine to step.
  void _advance(double seconds) =>
      isAttached ? stepEngine(stepTime: seconds) : update(seconds);

  /// Whether the lamps of [area] shine right now. They flicker in a broken room
  /// and are out in a wrecked one.
  bool isLampLit(Area area) => switch (area.look) {
    _ when !_phase.isDark => false,
    DamageLook.none || DamageLook.scuffed => true,
    // Off for a moment every few seconds, far too slow to be a strobe. All of
    // them start lit, because with less motion they stay as they start.
    DamageLook.broken => (_ticks + 20 + area.id.index * 17) % 60 >= 5,
    DamageLook.wrecked => false,
  };
}

/// The drawing order, from back to front. The gaps leave room for other scenes.
abstract final class InnLayer {
  static const sky = 0;

  /// Snow and such, behind the inn.
  static const air = 5;
  static const exterior = 10;

  /// What a festival puts beside the inn.
  static const yard = 15;
  static const roomBack = 20;

  /// Behind furniture and guests, so that whatever stands in front of the fire
  /// covers it.
  static const light = 30;
  static const garland = 35;
  static const firefly = 37;
  static const decoration = 40;
  static const sleeper = 50;
  static const bed = 60;
  static const walker = 70;
  static const roomFront = 80;
  static const damage = 90;
  static const sparkle = 95;
}
