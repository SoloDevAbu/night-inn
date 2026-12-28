import 'art.dart';
import 'colors.dart';
import 'rooms/parts.dart';
import 'sheet.dart';

/// Everything outside the rooms.
List<Sprite> exteriorSprites() => [
  Sprite.still('roof_bedrooms', _pitchedRoof(184, 46)),
  Sprite.still('roof_bedrooms_lights', _roofLights(184, 46, 31, _dormerWindow)),
  Sprite.still('roof_tower', _spire()),
  Sprite.still('roof_tower_lights', _roofLights(184, 92, 60, _spireWindow)),
  Sprite.still('roof_kitchen', _leanTo()),
  Sprite.still('chimney', _chimney()),
  Sprite.still('sign', _sign()),
  Sprite.still('tree', _tree()),
  Sprite.still('pine', _pine()),
  Sprite.still('bush', _bush()),
  Sprite.still('gravestone', _gravestone()),
  Sprite.still('cloud', _cloud(48, 18, _nightCloud)),
  Sprite.still('cloud_day', _cloud(48, 18, _dayCloud)),
  Sprite.still('cloud_small', _cloud(28, 11, _nightCloud)),
  Sprite.still('cloud_small_day', _cloud(28, 11, _dayCloud)),
  Sprite.still('moon', _moon()),
  Sprite.still('ground', _ground()),
  Sprite.still('wall_left', _wall(left: true)),
  Sprite.still('wall_right', _wall(left: false)),
];

/// Shingles in rows, like the inn on the title screen.
void _shingles(Art a, List<(int, int)> outline, {int phase = 0}) {
  final mask = Art(a.width, a.height)..poly(outline, 1);
  for (var y = 0; y < a.height; y++) {
    for (var x = 0; x < a.width; x++) {
      if (!mask.filled(x, y)) continue;
      final row = y ~/ 5;
      final column = (x + row * 4 + phase) % 8;
      final edge = !mask.filled(x - 1, y) || !mask.filled(x, y - 1);
      a.px(x, y, switch ((y % 5, column)) {
        _ when edge => Ink.rose[4],
        (4, _) => Ink.rose[1],
        (_, 7) => Ink.rose[2],
        (0, _) => Ink.rose[4],
        _ => Ink.rose[3],
      });
    }
  }
}

Art _pitchedRoof(int w, int h) {
  final a = Art(w, h);
  _shingles(a, [(0, h - 5), (34, 2), (w - 34, 2), (w, h - 5)]);
  a
    ..box(2, h - 5, w - 4, 5, Tones.darkWood)
    ..box(32, 0, w - 64, 4, Tones.wine);
  // Dormer window.
  final x = w ~/ 2;
  a
    ..shape([(x - 17, 25), (x, 8), (x + 17, 25)], Tones.wine)
    ..box(x - 12, 24, 24, 17, Tones.night)
    ..box(x - 7, 25, 14, 13, Tones.darkWood)
    ..outline(Ink.outline);
  _dormerWindow(a);
  return a;
}

Art _spire() {
  const w = 184;
  const h = 92;
  final a = Art(w, h);
  _shingles(a, const [
    (0, h - 5),
    (30, 62),
    (64, 40),
    (w ~/ 2 - 2, 14),
    (w ~/ 2 + 2, 14),
    (w - 64, 40),
    (w - 30, 62),
    (w, h - 5),
  ]);
  const x = w ~/ 2;
  a
    ..box(2, h - 5, w - 4, 5, Tones.darkWood)
    // A round window, and a bat on the weather vane.
    ..ball(x - 9, 52, 18, 18, Tones.darkWood)
    ..rect(x - 1, 3, 2, 14, Ink.gold[2])
    ..rows(
      x - 7,
      2,
      [
        '#.....##.....#',
        '##...####...##',
        '##############',
        '.############.',
        '..#.##..##.#..',
      ],
      {'#': Ink.night[4]},
    )
    ..outline(Ink.outline);
  _spireWindow(a);
  return a;
}

void _dormerWindow(Art a) {
  final x = a.width ~/ 2;
  a
    ..rect(x - 5, 27, 10, 9, Ink.gold[3])
    ..rect(x - 1, 27, 2, 9, Ink.wood[2])
    ..rect(x - 5, 31, 10, 1, Ink.wood[2]);
}

void _spireWindow(Art a) {
  final x = a.width ~/ 2;
  a
    ..oval(x - 7, 54, 14, 14, Ink.gold[3])
    ..rect(x - 1, 54, 2, 14, Ink.wood[2])
    ..rect(x - 7, 60, 14, 2, Ink.wood[2]);
}

/// Only the lit window of a roof, to draw over a darkened one.
Art _roofLights(int w, int h, int windowY, void Function(Art a) window) {
  final a = Art(w, h);
  paintGlow(a, w ~/ 2, windowY, 15);
  window(a);
  return a;
}

Art _leanTo() {
  const w = 176;
  const h = 26;
  final a = Art(w, h);
  _shingles(a, const [
    (1, 1),
    (w - 24, 1),
    (w - 1, h - 5),
    (1, h - 5),
  ], phase: 3);
  a
    ..box(1, h - 5, w - 3, 5, Tones.darkWood)
    ..outline(Ink.outline);
  return a;
}

Art _chimney() {
  final a = Art(20, 34)
    ..box(3, 6, 14, 28, Tones.night, shade: 2)
    ..box(1, 2, 18, 5, tone(Ink.night, 5));
  for (var y = 10; y < 34; y += 5) {
    a
      ..rect(4, y, 12, 1, Ink.night[3])
      ..rect(y.isEven ? 7 : 11, y - 4, 1, 4, Ink.night[3]);
  }
  return a..outline(Ink.outline);
}

/// The sign that hangs outside. The user names the inn, so it has a moon
/// instead of a word.
Art _sign() {
  final a = Art(32, 32)
    ..box(0, 2, 30, 3, Tones.darkWood)
    ..rect(7, 5, 1, 4, Ink.gray[4])
    ..rect(23, 5, 1, 4, Ink.gray[4])
    ..box(2, 9, 27, 20, Tones.wood)
    ..rect(4, 11, 23, 16, Ink.night[2])
    ..form(Tones.gold, (m) {
      m
        ..oval(9, 12, 13, 14, 1)
        ..oval(14, 11, 12, 12, 0);
    })
    ..dots([(20, 15), (23, 21), (7, 13)], Ink.night[9]);
  return a..outline(Ink.outline);
}

Art _tree() {
  final a = Art(56, 88)
    ..form(Tones.darkWood, (m) {
      m
        ..poly([(24, 88), (26, 40), (33, 40), (36, 88)], 1)
        ..line(28, 52, 14, 34, 1, thick: 3)
        ..line(31, 48, 44, 30, 1, thick: 3);
    }, shade: 2)
    ..form(Tones.darkLeaf, (m) {
      m
        ..oval(1, 20, 32, 28, 1)
        ..oval(24, 18, 31, 28, 1)
        ..oval(11, 1, 34, 34, 1);
    }, shade: 3)
    ..rect(28, 60, 5, 6, Ink.outline)
    ..rect(29, 62, 1, 1, Ink.gold[3])
    ..rect(31, 62, 1, 1, Ink.gold[3]);
  for (var i = 0; i < 22; i++) {
    final x = 6 + (i * 17) % 44;
    final y = 6 + (i * 11) % 34;
    if (a.get(x, y) == Ink.leaf[2]) a.rect(x, y, 2, 1, Ink.leaf[3]);
  }
  return a..outline(Ink.outline);
}

Art _pine() {
  final a = Art(40, 80)..box(17, 66, 6, 14, Tones.darkWood);
  for (final (top, bottom, half) in [(38, 70, 19), (20, 50, 15), (2, 30, 11)]) {
    a.shape(
      [(20, top), (20 + half, bottom), (20 - half, bottom)],
      (light: Ink.leaf[2], mid: Ink.leaf[1], dark: Ink.leaf[0]),
      shade: 2,
    );
  }
  return a..outline(Ink.outline);
}

Art _bush() => Art(32, 18)
  ..form(Tones.darkLeaf, (m) {
    m
      ..oval(1, 5, 16, 18, 1)
      ..oval(14, 6, 17, 18, 1)
      ..oval(7, 1, 18, 20, 1);
  }, shade: 2)
  ..dots([(8, 9), (14, 5), (21, 8), (25, 12), (17, 12)], Ink.leaf[3])
  ..outline(Ink.outline);

Art _gravestone() => Art(20, 22)
  ..form(Tones.stone, (m) {
    m
      ..oval(3, 1, 14, 14, 1)
      ..rect(3, 8, 14, 12, 1);
  }, shade: 2)
  ..rows(6, 7, ['##.##.##', '#...#..#'], {'#': Ink.gray[1]})
  ..rect(7, 12, 6, 1, Ink.gray[1])
  ..rect(0, 20, 20, 2, Ink.leaf[1])
  ..outline(Ink.outline);

final Tone _nightCloud = tone(Ink.night, 5);
final Tone _dayCloud = (
  light: Ink.gray[6],
  mid: Ink.gray[6],
  dark: Ink.blue[5],
);

Art _cloud(int w, int h, Tone tone) => Art(w, h)
  ..form(tone, (m) {
    m
      ..oval(0, h ~/ 3, w ~/ 2, h - h ~/ 3, 1)
      ..oval(w ~/ 5, 0, w ~/ 2, h, 1)
      ..oval(w ~/ 2, h ~/ 4, w ~/ 2, h - h ~/ 4, 1);
  }, shade: 2);

Art _moon() => Art(32, 32)
  ..ball(1, 1, 30, 30, (
    light: Ink.gray[6],
    mid: Ink.gold[5],
    dark: Ink.gold[4],
  ), shade: 2)
  ..oval(8, 8, 6, 5, Ink.gold[4])
  ..oval(18, 14, 8, 7, Ink.gold[4])
  ..oval(10, 21, 5, 4, Ink.gold[4]);

/// Repeats sideways.
Art _ground() {
  final a = Art(64, 32)
    ..rect(0, 2, 64, 30, Ink.wood[0])
    ..rect(0, 2, 64, 4, Ink.leaf[1])
    ..rect(0, 2, 64, 1, Ink.leaf[2]);
  for (var x = 0; x < 64; x += 4) {
    a
      ..rect(x, 6, 2, 1 + x % 3, Ink.leaf[1])
      ..px(x + 1, 1, Ink.leaf[2])
      ..px(x + 2, x % 8 == 0 ? 0 : 1, Ink.leaf[2]);
  }
  for (var i = 0; i < 9; i++) {
    a.ball(2 + i % 3 * 20 + i % 4 * 2, 11 + i ~/ 3 * 7, 6, 4, Tones.iron);
  }
  return a;
}

/// The outside edge of one floor, 8 wide.
Art _wall({required bool left}) {
  final a = Art(8, roomHeight)
    ..rect(0, 0, 8, roomHeight, Ink.night[4])
    ..rect(left ? 0 : 7, 0, 1, roomHeight, Ink.outline)
    ..rect(left ? 1 : 6, 0, 1, roomHeight, left ? Ink.night[6] : Ink.night[3])
    ..rect(left ? 7 : 0, 0, 1, roomHeight, Ink.wood[1]);
  for (var y = 5; y < roomHeight; y += 8) {
    a
      ..rect(left ? 2 : 1, y, 5, 1, Ink.night[3])
      ..rect(y % 16 == 5 ? 3 : 5, y - 5, 1, 5, Ink.night[3]);
  }
  return a
    ..rect(0, 0, 8, 6, Ink.wood[2])
    ..rect(0, 0, 8, 1, Ink.wood[3])
    ..rect(0, 5, 8, 1, Ink.wood[1]);
}
