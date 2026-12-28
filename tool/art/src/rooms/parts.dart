import '../art.dart';
import '../colors.dart';

/// Size of a room, 10x6 tiles of 16 pixels.
const roomWidth = 160;
const roomHeight = 96;

/// Where the wall ends and the floor begins.
const floorTop = 80;

/// The row under the feet of everyone in a room.
const feetY = 88;

/// How a room's walls, floor and woodwork look.
class RoomStyle {
  const new({
    required this.wall,
    required this.pattern,
    required this.trim,
    required this.floor,
    this.panel,
  });

  final int wall;

  /// A slightly different shade for the wallpaper.
  final int pattern;
  final Tone trim;
  final Tone floor;

  /// Wooden panels along the lower half of the wall.
  final Tone? panel;
}

enum Wallpaper { bare, stripes, diamonds, flowers, tiles, stones }

void paintShell(Art a, RoomStyle style, Wallpaper paper) {
  a.rect(0, 0, roomWidth, floorTop, style.wall);
  _paintPaper(a, style.pattern, paper);
  // The wall is darker just under the ceiling.
  a.rect(0, 6, roomWidth, 1, Ink.night[1]);
  if (style.panel case final panel?) {
    a.rect(0, 58, roomWidth, 18, panel.mid);
    for (var x = 0; x < roomWidth; x += 16) {
      a
        ..rect(x, 60, 1, 15, panel.dark)
        ..rect(x + 1, 60, 1, 15, panel.light)
        ..rect(x + 4, 63, 9, 1, panel.dark)
        ..rect(x + 4, 63, 1, 10, panel.dark)
        ..rect(x + 4, 72, 9, 1, panel.light)
        ..rect(x + 12, 63, 1, 10, panel.light);
    }
    a
      ..rect(0, 57, roomWidth, 1, panel.light)
      ..rect(0, 58, roomWidth, 1, panel.dark);
  }
  // Ceiling beam and skirting board.
  a
    ..rect(0, 0, roomWidth, 6, style.trim.mid)
    ..rect(0, 0, roomWidth, 1, style.trim.light)
    ..rect(0, 5, roomWidth, 1, style.trim.dark)
    ..rect(0, 76, roomWidth, 4, style.trim.mid)
    ..rect(0, 76, roomWidth, 1, style.trim.light)
    ..rect(0, 79, roomWidth, 1, style.trim.dark);
  paintBoards(a, style.floor);
}

void _paintPaper(Art a, int color, Wallpaper paper) {
  switch (paper) {
    case Wallpaper.bare:
      a.dots([
        for (var i = 0; i < 40; i++) ((i * 37) % 160, 8 + (i * 23) % 66),
      ], color);
    case Wallpaper.stripes:
      for (var x = 2; x < roomWidth; x += 8) {
        a.rect(x, 6, 3, 74, color);
      }
    case Wallpaper.diamonds:
      for (var y = 10; y < floorTop; y += 8) {
        for (var x = (y - 10) % 16 == 0 ? 4 : 12; x < roomWidth; x += 16) {
          a.dots([
            (x, y - 1),
            (x - 1, y),
            (x, y),
            (x + 1, y),
            (x, y + 1),
          ], color);
        }
      }
    case Wallpaper.flowers:
      for (var y = 12; y < floorTop; y += 10) {
        for (var x = (y - 12) % 20 == 0 ? 5 : 13; x < roomWidth; x += 16) {
          a.dots([
            (x - 1, y - 1),
            (x + 1, y - 1),
            (x - 1, y + 1),
            (x + 1, y + 1),
            (x, y + 2),
            (x, y + 3),
          ], color);
        }
      }
    case Wallpaper.tiles:
      for (var y = 6; y < floorTop; y += 8) {
        a.rect(0, y, roomWidth, 1, color);
      }
      for (var x = 0; x < roomWidth; x += 8) {
        a.rect(x, 6, 1, 74, color);
      }
    case Wallpaper.stones:
      for (var row = 0; row * 9 < 74; row++) {
        final y = 6 + row * 9;
        a.rect(0, y, roomWidth, 1, color);
        for (var x = row.isEven ? 6 : 16; x < roomWidth; x += 20) {
          a.rect(x + (row * 5) % 4, y, 1, 9, color);
        }
      }
  }
}

void paintBoards(Art a, Tone tone) {
  a
    ..rect(0, floorTop, roomWidth, 16, tone.mid)
    ..rect(0, floorTop, roomWidth, 1, tone.dark)
    ..rect(0, 84, roomWidth, 1, tone.dark)
    ..rect(0, 90, roomWidth, 1, tone.dark)
    ..rect(0, 85, roomWidth, 1, tone.light)
    ..rect(0, 94, roomWidth, 2, tone.dark);
  for (var i = 0; i < 6; i++) {
    a
      ..rect(12 + i * 27, 81, 1, 3, tone.dark)
      ..rect(25 + i * 27, 85, 1, 5, tone.dark)
      ..rect(6 + i * 27, 91, 1, 3, tone.dark);
  }
}

/// The doorway to the other floors.
void paintStairs(Art a, Tone frame) {
  a
    ..form(frame, (m) {
      m
        ..rect(132, 50, 24, 30, 1)
        ..oval(132, 41, 24, 20, 1);
    })
    ..rect(135, 52, 18, 28, Ink.night[0])
    ..oval(135, 44, 18, 16, Ink.night[0]);
  for (var step = 0; step < 6; step++) {
    final y = 76 - step * 4;
    final x = 135 + step * 3;
    a
      ..rect(x, y, 153 - x, 4, Ink.night[2])
      ..rect(x, y, 153 - x, 1, frame.light);
  }
  // Handrail.
  a.line(135, 66, 150, 47, frame.mid);
}

/// The way through to the next room: a post that stops above the guests.
void paintOpening(Art a, Tone frame, {required bool right}) {
  final x = right ? roomWidth - 4 : 0;
  a
    ..box(x, 6, 4, 38, frame)
    ..box(right ? x - 3 : x, 42, 7, 4, frame)
    ..rect(x, 46, 4, 34, Ink.night[1]);
}

/// A window with see-through panes, so the sky behind the room shows.
void paintWindow(
  Art a,
  int x,
  int y,
  int w,
  int h,
  Tone frame, {
  Tone? curtain,
  bool boarded = false,
}) {
  a
    ..box(x, y, w, h, frame)
    ..clear(x + 2, y + 2, w - 4, h - 4)
    ..rect(x + w ~/ 2 - 1, y + 2, 2, h - 4, frame.mid)
    ..rect(x + 2, y + h ~/ 2 - 1, w - 4, 2, frame.mid)
    ..box(x - 2, y + h, w + 4, 3, frame);
  if (boarded) {
    a.form(Tones.wood, (m) {
      m.line(x - 2, y + 4, x + w, y + 10, 1, thick: 4);
    });
  }
  if (curtain != null) {
    a
      ..rect(x - 4, y - 3, w + 8, 1, Ink.gold[2])
      ..shape([
        (x - 3, y - 2),
        (x + w ~/ 3, y - 2),
        (x + 2, y + h ~/ 2 + 2),
        (x + 3, y + h + 1),
        (x - 3, y + h + 1),
      ], curtain)
      ..shape([
        (x + w + 3, y - 2),
        (x + w - w ~/ 3, y - 2),
        (x + w - 2, y + h ~/ 2 + 2),
        (x + w - 3, y + h + 1),
        (x + w + 3, y + h + 1),
      ], curtain)
      ..rect(x - 3, y + h ~/ 2 + 2, 5, 1, Ink.gold[3])
      ..rect(x + w - 2, y + h ~/ 2 + 2, 5, 1, Ink.gold[3]);
  }
}

/// A wall lamp. The flame is at the same place in every style.
void paintWallLamp(Art a, int x, int y, int level) {
  final metal = level < 3 ? Tones.iron : Tones.gold;
  a
    ..rect(x - 1, y + 5, 3, 5, metal.dark)
    ..rect(x, y + 5, 1, 5, metal.mid)
    ..rect(x - 2, y + 4, 5, 2, metal.mid)
    ..rect(x - 2, y + 4, 5, 1, metal.light);
  if (level >= 4) {
    a
      ..rect(x - 3, y - 3, 7, 1, metal.mid)
      ..rect(x - 3, y - 2, 1, 6, metal.light)
      ..rect(x + 3, y - 2, 1, 6, metal.dark)
      ..px(x, y - 4, metal.light);
  }
  paintFlame(a, x, y);
}

/// A small flame, 3 wide and 5 high, standing on y + 3.
void paintFlame(Art a, int x, int y, {int step = 0}) {
  a
    ..rect(x - 1, y, 3, 3, Ink.gold[3])
    ..px(x, y - 1, Ink.gold[3])
    ..px(step.isEven ? x : x + 1, y - 2, Ink.gold[2])
    ..rect(x, y + 1, 1, 3, Ink.gold[5]);
}

/// Hard-edged rings of light around a lamp.
void paintGlow(Art a, int x, int y, int radius) {
  const rings = [0x1FFFC857, 0x33FFC857, 0x4DFFE59A];
  for (final (index, color) in rings.indexed) {
    final r = radius * (3 - index) ~/ 3;
    a.oval(x - r, y - r, r * 2 + 1, r * 2 + 1, color);
  }
}

void paintPicture(Art a, int x, int y, int w, int h, int kind) {
  a
    ..box(x, y, w, h, Tones.gold)
    ..rect(x + 2, y + 2, w - 4, h - 4, Ink.night[2]);
  final middle = x + w ~/ 2;
  final bottom = y + h - 2;
  switch (kind) {
    case 0: // Hills under a moon.
      a
        ..rect(x + 2, y + 2, w - 4, h - 4, Ink.blue[1])
        ..rect(x + w - 6, y + 3, 2, 2, Ink.gold[5])
        ..rect(x + 2, bottom - 3, w - 4, 3, Ink.leaf[2])
        ..rect(x + 3, bottom - 5, 5, 2, Ink.leaf[2]);
    case 1: // A stern ancestor.
      a
        ..rect(x + 2, y + 2, w - 4, h - 4, Ink.rose[1])
        ..rect(middle - 3, bottom - 3, 6, 3, Ink.night[1])
        ..rect(middle - 2, bottom - 8, 4, 5, Ink.skin[3])
        ..rect(middle - 2, bottom - 9, 4, 2, Ink.gray[4])
        ..px(middle - 1, bottom - 6, Ink.outline)
        ..px(middle + 1, bottom - 6, Ink.outline);
    default: // A little ship.
      a
        ..rect(x + 2, y + 2, w - 4, h - 4, Ink.blue[4])
        ..rect(x + 2, bottom - 3, w - 4, 3, Ink.blue[2])
        ..rect(middle - 3, bottom - 5, 7, 2, Ink.wood[3])
        ..rect(middle, bottom - 9, 1, 4, Ink.wood[1])
        ..rect(middle + 1, bottom - 9, 2, 3, Ink.gray[6]);
  }
}

void paintRug(Art a, int x, int w, Tone tone) {
  a
    ..rect(x, 86, w, 6, tone.mid)
    ..rect(x + 1, 85, w - 2, 1, tone.dark)
    ..rect(x + 1, 92, w - 2, 1, tone.dark)
    ..rect(x + 2, 87, w - 4, 1, Ink.gold[2])
    ..rect(x + 2, 90, w - 4, 1, Ink.gold[2]);
  for (var i = x + 6; i < x + w - 6; i += 8) {
    a.rect(i, 88, 3, 2, tone.light);
  }
  for (var y = 86; y < 92; y += 2) {
    a
      ..px(x - 1, y, Ink.gold[4])
      ..px(x + w, y, Ink.gold[4]);
  }
}

/// A cobweb in an upper corner.
void paintCobweb(Art a, int x, int y, int size, {bool mirror = false}) {
  int at(int dx) => mirror ? x - dx : x + dx;
  final color = Ink.night[6];
  a
    ..line(at(0), y, at(size), y + size ~/ 4, color)
    ..line(at(0), y, at(size * 3 ~/ 4), y + size * 3 ~/ 4, color)
    ..line(at(0), y, at(size ~/ 4), y + size, color);
  for (final part in [2, 3]) {
    final s = size * part ~/ 4;
    a
      ..line(at(s), y + s ~/ 4, at(s * 5 ~/ 8), y + s * 5 ~/ 8, color)
      ..line(at(s * 5 ~/ 8), y + s * 5 ~/ 8, at(s ~/ 4), y + s, color);
  }
}

/// A plant in a pot that stands on [bottom].
void paintPlant(Art a, int x, int bottom, int size) {
  a
    ..shape([
      (x - 4, bottom - 6),
      (x + 5, bottom - 6),
      (x + 3, bottom),
      (x - 2, bottom),
    ], Tones.orange)
    ..form(Tones.leaf, (m) {
      m
        ..line(x, bottom - 7, x - size ~/ 2, bottom - 8 - size, 1, thick: 2)
        ..line(x, bottom - 7, x, bottom - 10 - size, 1, thick: 2)
        ..line(x, bottom - 7, x + size ~/ 2, bottom - 7 - size, 1, thick: 2)
        ..line(x, bottom - 7, x - size ~/ 2 - 2, bottom - 10, 1, thick: 2)
        ..line(x, bottom - 7, x + size ~/ 2 + 2, bottom - 11, 1, thick: 2);
    });
}

/// Books standing side by side on a shelf whose top is [bottom].
void paintBooks(Art a, int x, int bottom, int w, int seed) {
  final colors = [
    Ink.rose[3],
    Ink.blue[2],
    Ink.leaf[3],
    Ink.gold[2],
    Ink.purple[2],
    Ink.gray[4],
  ];
  var at = x;
  for (var i = seed; at < x + w; i++) {
    final thickness = 1 + (i * 7) % 3;
    final height = 5 + (i * 5) % 3;
    final width = at + thickness > x + w ? x + w - at : thickness;
    a
      ..rect(at, bottom - height, width, height, colors[(i * 11) % 6])
      ..px(at, bottom - height + 1, Ink.gold[4]);
    at += width;
  }
}
