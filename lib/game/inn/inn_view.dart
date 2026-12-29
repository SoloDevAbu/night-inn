import 'dart:async';

import 'package:flame/components.dart' show Component;
import 'package:flame/game.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/game/effects/sparkle_layer.dart';
import 'package:night_inn/game/inn/day_phase.dart';
import 'package:night_inn/game/inn/inn_camera.dart';
import 'package:night_inn/game/inn/inn_game.dart';
import 'package:night_inn/game/inn/inn_layout.dart';
import 'package:night_inn/game/inn/inn_scene_state.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';

/// Told which room was tapped, and which `Placement` tile in it. Returns
/// whether that was all; otherwise the camera moves as usual.
typedef InnRoomTap = bool Function(AreaId area, int tileX, int tileY);

/// Shows an inn. Drag and pinch to look around, tap a room for a close-up, and
/// tap it again, or beside the inn, to go back.
///
/// It stands still while it is hidden or when the user asks for less motion.
class InnView extends StatelessWidget {
  const new({
    required this.sprites,
    required this.state,
    required this.phase,
    required this.semanticLabel,
    this.layers,
    this.onRoomTap,
    super.key,
  });

  final InnSprites sprites;
  final InnSceneState state;
  final DayPhase phase;

  /// Says what the picture shows.
  final String semanticLabel;

  /// Makes more components for the game's world, such as monsters or speech
  /// bubbles. They find the guests and the inn through `HasGameReference`.
  /// Called once for each [InnGame].
  final List<Component> Function()? layers;

  final InnRoomTap? onRoomTap;

  @override
  Widget build(BuildContext context) => Semantics(
    label: semanticLabel,
    image: true,
    child: ExcludeSemantics(
      child: PixelFrames(
        count: 2,
        frameTime: InnGame.tickTime,
        builder: (context, frame) => _InnStage(
          // Another inn has another crowd, and other sprites another game.
          key: ValueKey((state.inn.id, state.inn.seed, sprites)),
          sprites: sprites,
          state: state,
          phase: phase,
          frame: frame,
          isStill: MediaQuery.disableAnimationsOf(context),
          layers: layers,
          onRoomTap: onRoomTap,
        ),
      ),
    ),
  );
}

class _InnStage extends StatefulWidget {
  const new({
    required this.sprites,
    required this.state,
    required this.phase,
    required this.frame,
    required this.isStill,
    required this.layers,
    required this.onRoomTap,
    super.key,
  });

  final InnSprites sprites;
  final InnSceneState state;
  final DayPhase phase;
  final ValueListenable<int> frame;
  final bool isStill;
  final List<Component> Function()? layers;
  final InnRoomTap? onRoomTap;

  @override
  State<_InnStage> createState() => _InnStageState();
}

class _InnStageState extends State<_InnStage>
    with SingleTickerProviderStateMixin {
  late final InnGame _game;
  late final InnCamera _camera;
  late final AnimationController _flight;
  double _pixelRatio = 1;

  InnShot _from = (center: Offset.zero, zoom: 1);
  InnShot _to = (center: Offset.zero, zoom: 1);

  /// The room in close-up.
  AreaId? _closeUp;

  double _pinchZoom = 1;
  Offset _pinchArt = Offset.zero;

  @override
  void initState() {
    super.initState();
    _game = InnGame(
      sprites: widget.sprites,
      state: widget.state,
      phase: widget.phase,
      isStill: widget.isStill,
    );
    unawaited(_game.world.addAll([SparkleLayer(), ...?widget.layers?.call()]));
    _camera = InnCamera(widget.state.inn);
    _flight = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    )..addListener(_fly);
    widget.frame.addListener(_game.tick);
  }

  @override
  void didUpdateWidget(_InnStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.frame != widget.frame) {
      oldWidget.frame.removeListener(_game.tick);
      widget.frame.addListener(_game.tick);
    }
    _camera.follow(widget.state.inn);
    _game
      ..look(_camera, _pixelRatio)
      ..show(widget.state, widget.phase, isStill: widget.isStill);
  }

  @override
  void dispose() {
    widget.frame.removeListener(_game.tick);
    _flight.dispose();
    super.dispose();
  }

  void _show(InnShot shot) {
    _camera.moveTo(shot);
    _game
      ..look(_camera, _pixelRatio)
      ..redraw();
  }

  void _flyTo(InnShot shot) {
    if (MediaQuery.disableAnimationsOf(context)) {
      _flight.stop();
      _show(shot);
      return;
    }
    _from = _camera.shot;
    _to = shot;
    _flight.forward(from: 0);
  }

  void _fly() {
    final t = Curves.easeOutCubic.transform(_flight.value);
    _show((
      center: Offset.lerp(_from.center, _to.center, t)!,
      zoom: _from.zoom + (_to.zoom - _from.zoom) * t,
    ));
  }

  void _tap(TapUpDetails details) {
    final point = _camera.toArt(details.localPosition * _pixelRatio);
    final area = InnLayout.areaAt(widget.state.inn, point);
    if (area != null) {
      final inRoom = point - InnLayout.rectOf(area).topLeft;
      final isDone = widget.onRoomTap?.call(
        area,
        inRoom.dx ~/ InnLayout.tile,
        inRoom.dy ~/ InnLayout.tile,
      );
      if (isDone ?? false) return;
    }
    _closeUp = area == _closeUp ? null : area;
    final closeUp = _closeUp;
    _flyTo(closeUp == null ? _camera.home : _camera.closeUpOf(closeUp));
  }

  void _startMove(ScaleStartDetails details) {
    _flight.stop();
    _closeUp = null;
    _pinchZoom = _camera.shot.zoom;
    _pinchArt = _camera.toArt(details.localFocalPoint * _pixelRatio);
  }

  void _move(ScaleUpdateDetails details) => _show(
    _camera.holding(
      _pinchArt,
      details.localFocalPoint * _pixelRatio,
      _pinchZoom * details.scale,
    ),
  );

  /// Lets a quick swipe glide on.
  void _endMove(ScaleEndDetails details) {
    const glideSeconds = 0.15;
    final speed = details.velocity.pixelsPerSecond * _pixelRatio;
    if (details.pointerCount > 0 || speed == Offset.zero) return;
    final shot = _camera.shot;
    _flyTo((
      center: shot.center - speed * glideSeconds / _camera.scale.toDouble(),
      zoom: shot.zoom,
    ));
  }

  @override
  Widget build(BuildContext context) {
    _pixelRatio = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        _camera.resize(constraints.biggest * _pixelRatio);
        _game.look(_camera, _pixelRatio);
        return GestureDetector(
          onTapUp: _tap,
          onScaleStart: _startMove,
          onScaleUpdate: _move,
          onScaleEnd: _endMove,
          child: ClipRect(
            // The game takes no keys, and its focus scope would be a trap.
            child: ExcludeFocus(
              child: GameWidget(game: _game, autofocus: false),
            ),
          ),
        );
      },
    );
  }
}
