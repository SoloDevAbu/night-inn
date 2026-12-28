import '../art.dart';
import '../colors.dart';
import 'parts.dart';

// Garden ---------------------------------------------------------------------

const gardenLamps = [(34, 40), (126, 40)];

void _paintGrass(Art a, int level) {
  final grass = level < 3 ? Tones.darkLeaf : Tones.leaf;
  a
    ..rect(0, 78, roomWidth, 18, grass.dark)
    ..rect(0, 78, roomWidth, 1, grass.mid);
  for (var i = 0; i < 46; i++) {
    final x = (i * 29) % 160;
    final y = 80 + (i * 13) % 15;
    a
      ..px(x, y, grass.mid)
      ..px(x + 1, y - 1, grass.mid);
  }
  for (var x = 1; x < roomWidth; x += 4) {
    a.px(x + x % 3, 77, grass.mid);
  }
  // The path: trodden earth first, stones later.
  final path = level < 3 ? Tones.darkWood : Tones.stone;
  a.rect(0, 85, roomWidth, 6, path.mid);
  for (var x = 0; x < roomWidth; x += 9) {
    a
      ..rect(x, 85, 8, 1, path.light)
      ..rect(x + 8, 85, 1, 6, path.dark)
      ..rect(x, 90, 9, 1, path.dark);
  }
}

void _paintFlower(Art a, int x, int bottom, int height, int color) {
  a
    ..rect(x, bottom - height, 1, height, Ink.leaf[3])
    ..px(x + 1, bottom - height ~/ 2, Ink.leaf[4])
    ..rect(x - 1, bottom - height - 1, 3, 1, color)
    ..rect(x, bottom - height - 2, 1, 3, color)
    ..px(x, bottom - height - 1, Ink.gold[4]);
}

final List<int> _petals = [
  Ink.rose[5],
  Ink.gold[3],
  Ink.purple[3],
  Ink.red[2],
  Ink.blue[4],
];

Art gardenBack(int level) {
  final a = Art(roomWidth, roomHeight);
  // Behind the fence: bushes, trimmed into shape once there is a gardener.
  if (level < 4) {
    for (var i = 0; i < 9; i++) {
      a.ball(
        i * 19 - 6,
        58 + (i * 7) % 9,
        24,
        26,
        level < 3 ? tone(Ink.leaf, 1) : Tones.darkLeaf,
        shade: 2,
      );
    }
  } else {
    a.box(0, 58, roomWidth, 22, Tones.darkLeaf, shade: 2);
    for (var i = 0; i < 60; i++) {
      a.px((i * 31) % 160, 60 + (i * 11) % 17, Ink.leaf[3]);
    }
    for (final x in [12, 74, 138]) {
      a
        ..rect(x + 5, 52, 2, 8, Ink.wood[2])
        ..ball(x, 40, 12, 13, Tones.leaf, shade: 2);
    }
  }
  // Fence.
  final post = level == 1
      ? Tones.darkWood
      : level < 4
      ? Tones.wood
      : Tones.cloth;
  for (var x = 2; x < roomWidth; x += 10) {
    // Some posts of the first fence have fallen over.
    if (level == 1 && (x == 52 || x == 112)) {
      a.form(post, (m) => m.line(x, 78, x + 12, 73, 1, thick: 4));
      continue;
    }
    a.shape([
      (x, 66),
      (x + 2, 63),
      (x + 3, 63),
      (x + 5, 66),
      (x + 5, 80),
      (x, 80),
    ], post);
  }
  a.rect(0, 70, roomWidth, 2, post.mid);
  if (level > 1) a.rect(0, 75, roomWidth, 2, post.mid);

  _paintGrass(a, level);

  // Apple tree.
  a.form(Tones.wood, (m) {
    m
      ..rect(90, 46, 7, 36, 1)
      ..line(92, 52, 84, 42, 1, thick: 3)
      ..line(94, 50, 103, 40, 1, thick: 3);
  }, shade: 2);
  if (level == 1) {
    a.form(Tones.wood, (m) {
      m
        ..line(84, 42, 78, 30, 1, thick: 2)
        ..line(94, 46, 95, 24, 1, thick: 2)
        ..line(103, 40, 110, 28, 1, thick: 2)
        ..line(80, 35, 86, 26, 1);
    });
  } else {
    a.form(level < 4 ? Tones.darkLeaf : Tones.leaf, (m) {
      m
        ..oval(72, 24, 26, 22, 1)
        ..oval(90, 22, 26, 24, 1)
        ..oval(80, 12, 26, 26, 1)
        ..rect(86, 36, 16, 10, 1);
    }, shade: 2);
    for (final (x, y) in [(78, 34), (88, 22), (99, 30), (106, 36), (92, 40)]) {
      a
        ..rect(x, y, 3, 3, Ink.red[2])
        ..px(x, y, Ink.red[3]);
    }
  }

  for (final (x, y) in gardenLamps) {
    _paintLantern(a, x, y, level);
  }

  if (level >= 3) {
    // A pond that becomes a fountain.
    final rim = level < 5 ? Tones.stone : Tones.cloth;
    a
      ..ball(44, 74, 36, 10, rim)
      ..oval(46, 75, 32, 6, Ink.blue[2])
      ..rect(52, 77, 8, 1, Ink.blue[4])
      ..rect(66, 78, 6, 1, Ink.blue[4]);
    if (level >= 4) {
      a
        ..box(59, 60, 6, 18, rim)
        ..ball(52, 57, 20, 6, rim)
        ..path([(62, 50), (57, 52), (54, 60), (53, 75)], Ink.blue[4])
        ..path([(62, 50), (67, 52), (70, 60), (71, 75)], Ink.blue[4])
        ..rect(61, 50, 2, 7, Ink.blue[5]);
    }
  }
  // Vegetables, then flowers.
  for (var i = 0; i < 2 + level; i++) {
    _paintFlower(a, 6 + (i * 5) % 22, 84, 4 + i % 3, _petals[i % 5]);
    _paintFlower(
      a,
      132 + (i * 5) % 24,
      84,
      4 + (i + 1) % 3,
      _petals[(i + 2) % 5],
    );
  }
  return a;
}

void _paintLantern(Art a, int x, int y, int level) {
  final metal = level < 4 ? Tones.iron : Tones.brass;
  a
    ..box(x - 1, y + 6, 3, 40, metal)
    ..rect(x - 3, y + 44, 7, 3, metal.dark)
    ..rect(x - 4, y - 5, 9, 2, metal.mid)
    ..rect(x - 2, y - 7, 5, 2, metal.mid)
    ..rect(x - 3, y - 3, 7, 8, Ink.wood[0])
    ..rect(x - 4, y - 3, 1, 8, metal.light)
    ..rect(x + 4, y - 3, 1, 8, metal.dark)
    ..rect(x - 4, y + 5, 9, 2, metal.mid);
  paintFlame(a, x, y);
}

Art gardenFront(int level) {
  final a = Art(roomWidth, roomHeight);
  final grass = level < 3 ? Tones.darkLeaf : Tones.leaf;
  for (var i = 0; i < 14; i++) {
    final x = 4 + i * 12;
    a
      ..rect(x, 91, 1, 5, grass.mid)
      ..rect(x + 2, 90, 1, 6, grass.light)
      ..rect(x + 4, 92, 1, 4, grass.mid);
    if (i % 5 < level - 1) {
      a.rect(x + 1, 89, 3, 2, _petals[i % 5]);
    }
  }
  if (level >= 4) {
    for (var x = 0; x < roomWidth; x += 8) {
      a.ball(x, 93, 9, 6, Tones.stone);
    }
  }
  return a;
}

Art gardenLights() {
  final a = Art(roomWidth, roomHeight);
  for (final (x, y) in gardenLamps) {
    paintGlow(a, x, y + 1, 24);
  }
  for (final (x, y) in gardenLamps) {
    paintFlame(a, x, y);
  }
  return a;
}

// Tower ----------------------------------------------------------------------

const towerLamps = [(12, 34), (68, 34), (124, 34)];

Art towerBack(int level) {
  final a = Art(roomWidth, roomHeight);
  final trim = [
    Tones.iron,
    Tones.darkWood,
    Tones.wood,
    Tones.lightWood,
    Tones.brass,
  ][level - 1];
  paintShell(
    a,
    RoomStyle(
      wall: level < 4 ? Ink.gray[2] : Ink.night[5],
      pattern: level < 4 ? Ink.gray[1] : Ink.night[4],
      trim: trim,
      floor: level < 3 ? Tones.stone : Tones.wood,
    ),
    Wallpaper.stones,
  );
  // Two tall arches open to the sky.
  for (final x in [22, 78]) {
    a
      ..form(level < 3 ? Tones.stone : tone(Ink.gray, 4), (m) {
        m
          ..rect(x - 3, 28, 42, 42, 1)
          ..oval(x - 3, 10, 42, 40, 1);
      })
      ..rect(x, 28, 36, 38, 0)
      ..oval(x, 13, 36, 36, 0)
      ..box(x - 5, 66, 46, 5, level < 3 ? Tones.stone : tone(Ink.gray, 4));
    if (level >= 2) {
      // Window bars.
      a
        ..rect(x + 17, 13, 2, 53, trim.mid)
        ..rect(x, 38, 36, 2, trim.mid);
    }
    if (level >= 5) {
      for (final (dx, color) in [
        (3, Ink.rose[4]),
        (12, Ink.gold[3]),
        (22, Ink.mint[2]),
        (30, Ink.purple[3]),
      ]) {
        a.shape(
          [
            (x + dx - 1, 62),
            (x + dx + 1, 59),
            (x + dx + 4, 62),
            (x + dx + 1, 66),
          ],
          (light: Ink.gray[6], mid: color, dark: color),
        );
      }
    }
  }
  for (final (x, y) in towerLamps) {
    paintWallLamp(a, x, y, level);
  }
  if (level == 1) {
    // Nobody has been up here for a while.
    paintCobweb(a, 0, 6, 16);
    a
      ..rect(94, 78, 5, 2, Ink.gray[4])
      ..rect(99, 79, 4, 1, Ink.gray[5]);
  }
  if (level >= 3) {
    // Star chart and books under the windows.
    a
      ..box(22, 71, 38, 10, Tones.wood)
      ..rect(24, 73, 34, 7, Ink.wood[0]);
    paintBooks(a, 24, 80, 34, level);
    a
      ..box(60, 50, 16, 20, Tones.lightWood)
      ..rect(62, 52, 12, 16, Ink.blue[1])
      ..path([(63, 64), (66, 57), (70, 60), (72, 54)], Ink.night[6])
      ..dots([(63, 64), (66, 57), (70, 60), (72, 54), (68, 65)], Ink.gold[4]);
  }
  if (level >= 2) {
    // Telescope.
    final brass = level < 4 ? Tones.stone : Tones.gold;
    a
      ..line(96, 64, 90, 81, Ink.wood[3])
      ..line(96, 64, 102, 81, Ink.wood[3])
      ..rect(96, 64, 1, 17, Ink.wood[3])
      ..form(brass, (m) {
        m
          ..line(90, 66, 104, 52, 1, thick: 4)
          ..line(103, 51, 108, 46, 1, thick: 6);
      });
  }
  if (level >= 4) paintRug(a, 40, 72, Tones.purple);
  paintStairs(a, trim);
  return a;
}

Art towerFront(int level) {
  final a = Art(roomWidth, roomHeight);
  if (level == 1) {
    a
      ..box(10, 80, 14, 13, Tones.wood)
      ..rect(12, 86, 10, 1, Ink.wood[2]);
  } else {
    // A globe and a stack of books.
    a
      ..box(10, 87, 16, 3, Tones.wine)
      ..box(11, 84, 14, 3, Tones.navy)
      ..box(9, 90, 17, 4, Tones.leaf);
    if (level >= 3) {
      a
        ..ball(12, 72, 11, 11, Tones.blue)
        ..dots([(15, 75), (16, 75), (16, 76), (19, 78), (18, 79)], Ink.leaf[4])
        ..rect(16, 83, 3, 1, Ink.gold[2]);
    }
  }
  a.outline(Ink.outline);
  return a;
}

Art towerLights() {
  final a = Art(roomWidth, roomHeight);
  for (final (x, y) in towerLamps) {
    paintGlow(a, x, y + 1, 18);
  }
  for (final (x, y) in towerLamps) {
    paintFlame(a, x, y);
  }
  return a;
}

// Basement -------------------------------------------------------------------

const basementLamps = [(58, 28), (118, 28)];

void _paintBarrel(Art a, int x, int y) {
  a
    ..form(Tones.wood, (m) {
      m
        ..rect(x + 1, y, 14, 18, 1)
        ..rect(x, y + 4, 16, 10, 1);
    })
    ..rect(x + 1, y + 3, 14, 2, Ink.gray[3])
    ..rect(x + 1, y + 13, 14, 2, Ink.gray[3])
    ..rect(x + 5, y, 1, 18, Ink.wood[2])
    ..rect(x + 10, y, 1, 18, Ink.wood[2]);
}

void _paintCrystal(Art a, int x, int bottom, int size, Tone tone) {
  a
    ..shape([
      (x - 3, bottom),
      (x - 3, bottom - size),
      (x, bottom - size - 4),
      (x + 3, bottom - size),
      (x + 3, bottom),
    ], tone)
    ..shape([
      (x + 2, bottom),
      (x + 5, bottom - size ~/ 2),
      (x + 8, bottom - size ~/ 2 + 2),
      (x + 6, bottom),
    ], tone);
}

Art basementBack(int level, int step) {
  final a = Art(roomWidth, roomHeight);
  final trim = level < 3 ? Tones.iron : Tones.stone;
  paintShell(
    a,
    RoomStyle(
      wall: level < 4 ? Ink.gray[1] : Ink.night[2],
      pattern: level < 4 ? Ink.gray[0] : Ink.night[1],
      trim: trim,
      floor: level < 3 ? tone(Ink.gray, 1) : Tones.iron,
    ),
    Wallpaper.stones,
  );
  // Vaulted arches.
  for (final x in [44, 104]) {
    a
      ..box(x, 20, 7, 60, trim)
      ..box(x - 3, 17, 13, 4, trim)
      ..box(x - 2, 76, 11, 4, trim)
      ..form(trim, (m) {
        m.poly([(x - 14, 6), (x + 21, 6), (x + 9, 17), (x - 2, 17)], 1);
      });
  }

  // The old boiler.
  final copper = level < 3 ? Tones.iron : Tones.brass;
  a
    ..box(19, 6, 5, 34, copper)
    ..path([(30, 46), (40, 46), (40, 7)], copper.mid, thick: 3)
    ..form(copper, (m) {
      m
        ..rect(6, 46, 30, 35, 1)
        ..oval(6, 36, 30, 22, 1);
    }, shade: 2)
    ..rect(6, 56, 30, 1, copper.dark)
    ..dots([for (var x = 8; x < 36; x += 5) (x, 58)], copper.light)
    ..rect(12, 62, 18, 13, Ink.outline)
    ..ball(17, 45, 8, 8, Tones.cloth)
    ..line(21, 49, step == 0 ? 23 : 22, 46, Ink.red[2]);
  _paintSmallFire(a, step);
  for (var x = 14; x < 30; x += 4) {
    a.rect(x, 62, 1, 13, copper.mid);
  }

  for (final (x, y) in basementLamps) {
    paintWallLamp(a, x, y, level);
  }

  // Wine shelf.
  if (level >= 2) {
    a
      ..box(66, 40, 34, 40, Tones.darkWood)
      ..rect(68, 42, 30, 36, Ink.wood[0]);
    for (var row = 0; row < 4; row++) {
      a.rect(68, 50 + row * 9, 30, 1, Ink.wood[3]);
      for (var i = 0; i < 5; i++) {
        if ((row * 5 + i * 3) % 7 >= level + 1) continue;
        a
          ..oval(69 + i * 6, 44 + row * 9, 5, 5, Ink.leaf[2])
          ..px(71 + i * 6, 46 + row * 9, Ink.leaf[4]);
      }
    }
  } else {
    paintCobweb(a, 159, 6, 16, mirror: true);
    a
      ..rect(74, 78, 14, 2, Ink.blue[1])
      ..rect(77, 77, 8, 1, Ink.blue[3]);
  }
  if (level >= 3) {
    _paintCrystal(a, 54, 82, 9, Tones.purple);
    _paintCrystal(a, 114, 82, 7, Tones.mint);
  }
  if (level >= 4) {
    // A secret drawing on the wall.
    a
      ..form((light: Ink.mint[3], mid: Ink.mint[2], dark: Ink.mint[1]), (m) {
        m
          ..oval(76, 14, 16, 16, 1)
          ..oval(78, 16, 12, 12, 0);
      })
      ..rect(83, 19, 2, 6, Ink.mint[3])
      ..rect(81, 21, 6, 2, Ink.mint[3]);
  }
  if (level >= 5) paintRug(a, 48, 62, Tones.grape);
  paintStairs(a, trim);
  return a;
}

void _paintSmallFire(Art a, int step) {
  final heights = step == 0 ? [3, 7, 9, 6, 8, 4] : [4, 5, 10, 8, 6, 3];
  for (final (i, height) in heights.indexed) {
    a
      ..rect(15 + i * 2, 75 - height, 2, height, Ink.orange[1])
      ..rect(15 + i * 2, 75 - height ~/ 2, 2, height ~/ 2, Ink.gold[3]);
  }
}

Art basementFront(int level) {
  final a = Art(roomWidth, roomHeight);
  _paintBarrel(a, 92, 76);
  if (level >= 2) _paintBarrel(a, 74, 76);
  if (level >= 5) {
    // Treasure.
    a
      ..box(40, 82, 22, 11, Tones.wood)
      ..ball(41, 75, 20, 10, Tones.gold)
      ..rect(40, 82, 22, 2, Ink.gold[2])
      ..rect(50, 83, 3, 4, Ink.gold[4])
      ..dots([(45, 76), (53, 75), (57, 78)], Ink.gold[5])
      ..px(49, 77, Ink.red[2]);
  }
  a.outline(Ink.outline);
  return a;
}

Art basementLights(int step) {
  final a = Art(roomWidth, roomHeight);
  for (final (x, y) in basementLamps) {
    paintGlow(a, x, y + 1, 21);
  }
  paintGlow(a, 21, 69, 24);
  // The bars of the grate stay dark in front of the fire.
  final fire = Art(roomWidth, roomHeight);
  _paintSmallFire(fire, step);
  for (var x = 14; x < 30; x += 4) {
    fire.clear(x, 62, 1, 13);
  }
  a.draw(fire, 0, 0);
  for (final (x, y) in basementLamps) {
    paintFlame(a, x, y);
  }
  return a;
}
