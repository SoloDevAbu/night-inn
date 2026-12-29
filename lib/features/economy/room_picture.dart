import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/inn/placement_rules.dart';
import 'package:night_inn/game/inn/day_phase.dart';
import 'package:night_inn/game/inn/inn_layout.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';

/// The spot that a decoration is being moved to.
typedef RoomMarker = ({Footprint footprint, Placement placement, bool fits});

/// One room by day, without guests, as wide as whole pixels allow.
class RoomPicture extends StatelessWidget {
  const new({
    required this.art,
    required this.area,
    required this.room,
    required this.semanticLabel,
    this.decorations = const [],
    this.marker,
    this.onTap,
    this.canDrag,
    this.onDragStart,
    this.onDrag,
    super.key,
  });

  final InnSprites art;
  final AreaId area;

  /// Null shows the area while it is closed.
  final Area? room;
  final String semanticLabel;

  /// Those in other rooms or in storage are left out.
  final List<OwnedDecoration> decorations;
  final RoomMarker? marker;

  /// These get a position in art pixels from the top left of the room.
  final ValueChanged<Offset>? onTap;

  /// Whether a drag from here moves something. If not, it is left to the list
  /// around the picture.
  final bool Function(Offset art)? canDrag;
  final ValueChanged<Offset>? onDragStart;
  final ValueChanged<Offset>? onDrag;

  @override
  Widget build(BuildContext context) {
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final pixels = constraints.maxWidth * ratio ~/ InnLayout.roomWidth;
        final unit = math.max(1, pixels) / ratio;
        return Semantics(
          container: true,
          label: semanticLabel,
          image: true,
          child: Center(
            heightFactor: 1,
            child: PixelSnap(
              child: RawGestureDetector(
                excludeFromSemantics: true,
                gestures: _gestures(unit),
                child: CustomPaint(
                  size:
                      const Size(
                        InnLayout.roomWidth + 0.0,
                        InnLayout.roomHeight + 0.0,
                      ) *
                      unit,
                  painter: _RoomPainter(
                    art: art,
                    area: area,
                    room: room,
                    decorations: decorations,
                    marker: marker,
                    unit: unit,
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Map<Type, GestureRecognizerFactory> _gestures(double unit) => {
    if (onTap case final onTap?)
      TapGestureRecognizer:
          GestureRecognizerFactoryWithHandlers<TapGestureRecognizer>(
            TapGestureRecognizer.new,
            (tap) =>
                tap.onTapUp = (details) => onTap(details.localPosition / unit),
          ),
    if ((canDrag, onDragStart, onDrag) case (
      final canDrag?,
      final onDragStart?,
      final onDrag?,
    ))
      _PieceDrag: GestureRecognizerFactoryWithHandlers<_PieceDrag>(
        _PieceDrag.new,
        (drag) => drag
          ..canStart = ((position) => canDrag(position / unit))
          // A piece is picked up where the finger went down.
          ..dragStartBehavior = DragStartBehavior.down
          ..onStart = ((details) => onDragStart(details.localPosition / unit))
          ..onUpdate = ((details) => onDrag(details.localPosition / unit)),
      ),
  };
}

/// Starts only on a piece, and there wins against the list around it.
class _PieceDrag extends PanGestureRecognizer {
  new() {
    // A pan waits for twice this. It must be less than what any phone lets a
    // list wait for, which a phone's maker can set well below the usual 8.
    gestureSettings = const DeviceGestureSettings(touchSlop: 1);
  }

  bool Function(Offset position)? canStart;

  @override
  bool isPointerAllowed(PointerEvent event) =>
      (canStart?.call(event.localPosition) ?? false) &&
      super.isPointerAllowed(event);
}

/// Nearest neighbor: a pixel stays a pixel.
final _paint = Paint()
  ..isAntiAlias = false
  ..filterQuality = FilterQuality.none;

class _RoomPainter extends CustomPainter {
  const new({
    required this.art,
    required this.area,
    required this.room,
    required this.decorations,
    required this.marker,
    required this.unit,
  });

  final InnSprites art;
  final AreaId area;
  final Area? room;
  final List<OwnedDecoration> decorations;
  final RoomMarker? marker;
  final double unit;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..clipRect(Offset.zero & size, doAntiAlias: false)
      ..scale(unit);
    // Shows through the windows.
    final sky = DayPhase.day.sky;
    const band = InnLayout.roomHeight ~/ 3;
    for (final (index, color) in sky.indexed) {
      canvas.drawRect(
        Rect.fromLTWH(
          0,
          (index * band).toDouble(),
          InnLayout.roomWidth.toDouble(),
          band.toDouble(),
        ),
        Paint()
          ..color = color
          ..isAntiAlias = false,
      );
    }
    final room = this.room;
    if (room == null) {
      art.rooms.draw(canvas, InnSprites.locked(area), 0, 0, _paint);
    } else {
      _paintOpen(canvas, room);
    }
    canvas.restore();
  }

  void _paintOpen(Canvas canvas, Area room) {
    void draw(String? name) {
      if (name != null) art.rooms.draw(canvas, name, 0, 0, _paint);
    }

    draw(InnSprites.back(room));
    draw(InnSprites.damageBack(room));
    for (final piece in decorations) {
      final placement = piece.placement;
      if (placement == null ||
          placement.area != area ||
          !art.furniture.sprites.containsKey(piece.decorationId)) {
        continue;
      }
      art.furniture.draw(
        canvas,
        piece.decorationId,
        placement.x * InnLayout.tile,
        placement.y * InnLayout.tile,
        _paint,
      );
    }
    draw(InnSprites.front(room));
    draw(InnSprites.damageFront(room));

    final marker = this.marker;
    if (marker == null) return;
    const tile = InnLayout.tile;
    final (:footprint, :placement, :fits) = marker;
    final x = placement.x * tile;
    final y = placement.y * tile;
    final width = footprint.columns * tile;
    final height = footprint.rows * tile;
    final color = fits ? NightPalette.good : NightPalette.dangerLight;
    final pixels = PixelCanvas(canvas, scale: 1);
    // The dark line keeps the frame visible on every wall.
    for (final (inset, color) in [(0, NightPalette.outline), (1, color)]) {
      pixels
        ..rect(x + inset, y + inset, width - 2 * inset, 1, color)
        ..rect(x + inset, y + height - 1 - inset, width - 2 * inset, 1, color)
        ..rect(x + inset, y + inset, 1, height - 2 * inset, color)
        ..rect(x + width - 1 - inset, y + inset, 1, height - 2 * inset, color);
    }
  }

  @override
  bool shouldRepaint(_RoomPainter oldDelegate) =>
      oldDelegate.art != art ||
      oldDelegate.area != area ||
      oldDelegate.room != room ||
      !listEquals(oldDelegate.decorations, decorations) ||
      oldDelegate.marker != marker ||
      oldDelegate.unit != unit;
}

/// A decoration in a box of [size], as large as whole pixels allow.
class ItemPicture extends StatelessWidget {
  const new({
    required this.art,
    required this.id,
    this.size = 56,
    this.semanticLabel,
    super.key,
  });

  final InnSprites art;
  final String id;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final ratio = MediaQuery.devicePixelRatioOf(context);
    final sprite = art.furniture[id];
    final longest = math.max(sprite.width, sprite.height);
    final unit = math.max(1, size * ratio ~/ longest) / ratio;
    final picture = SizedBox.square(
      dimension: size,
      child: Center(
        child: PixelSnap(
          child: CustomPaint(
            size: Size(sprite.width * unit, sprite.height * unit),
            painter: _ItemPainter(art, id, unit),
          ),
        ),
      ),
    );
    final label = semanticLabel;
    if (label == null) return picture;
    return Semantics(label: label, image: true, child: picture);
  }
}

class _ItemPainter extends CustomPainter {
  const new(this.art, this.id, this.unit);

  final InnSprites art;
  final String id;
  final double unit;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(unit);
    art.furniture.draw(canvas, id, 0, 0, _paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ItemPainter oldDelegate) =>
      oldDelegate.art != art ||
      oldDelegate.id != id ||
      oldDelegate.unit != unit;
}
