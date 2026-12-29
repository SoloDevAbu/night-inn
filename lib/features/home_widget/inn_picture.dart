import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/components.dart' show Vector2;
import 'package:ni_widget/ni_widget.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/game/inn/day_phase.dart';
import 'package:night_inn/game/inn/inn_game.dart';
import 'package:night_inn/game/inn/inn_layout.dart';
import 'package:night_inn/game/inn/inn_scene_state.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';

/// The part of the inn that even a small widget shows: the lobby, the bedrooms
/// and some air around them.
final Rect innPictureFocus = Rect.fromLTRB(
  -16,
  InnLayout.rectOf(AreaId.bedrooms).top - 24,
  InnLayout.roomWidth + 16,
  InnLayout.groundY + 8,
);

/// Paints [area] of the inn, or else all of it, with one pixel for each art
/// pixel. Whoever calls this disposes the image.
Future<Image> paintInn(
  InnSprites sprites,
  InnSceneState state,
  DayPhase phase, {
  Rect? area,
}) async {
  final view = area ?? InnLayout.boundsOf(state.inn);
  // Still, so that everyone is where they are going and all lamps are lit.
  final game = InnGame(
    sprites: sprites,
    state: state,
    phase: phase,
    isStill: true,
  )..onGameResize(Vector2(view.width, view.height));
  // A widget would call this, and nothing public does the same.
  // ignore: invalid_use_of_internal_member
  await game.load();
  game
    ..mount()
    ..update(0);
  game.camera.viewfinder.position = Vector2(view.left, view.top);
  game.redraw();

  final recorder = PictureRecorder();
  final canvas = Canvas(recorder)
    ..clipRect(Offset.zero & view.size, doAntiAlias: false)
    ..drawColor(phase.sky.first, BlendMode.src);
  game.render(canvas);
  final picture = recorder.endRecording();
  try {
    return await picture.toImage(view.width.toInt(), view.height.toInt());
  } finally {
    picture.dispose();
    game.onRemove();
  }
}

Future<InnWidgetPicture> drawInnPicture(
  InnSprites sprites,
  InnSceneState state,
  DayPhase phase,
) async {
  final image = await paintInn(sprites, state, phase);
  final ByteData? bytes;
  try {
    bytes = await image.toByteData(format: ImageByteFormat.png);
  } finally {
    image.dispose();
  }
  final focus = innPictureFocus.shift(-InnLayout.boundsOf(state.inn).topLeft);
  return InnWidgetPicture(
    png: Uint8List.sublistView(bytes!),
    focusLeft: focus.left.toInt(),
    focusTop: focus.top.toInt(),
    focusWidth: focus.width.toInt(),
    focusHeight: focus.height.toInt(),
  );
}
