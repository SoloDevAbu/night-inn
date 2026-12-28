import '../art.dart';
import '../colors.dart';
import 'parts.dart';

T _byLevel<T>(int level, List<T> values) => values[level - 1];

final List<Tone> _trims = [
  Tones.darkWood,
  Tones.wood,
  Tones.wood,
  Tones.lightWood,
  Tones.brass,
];

final List<Tone> _floors = [
  Tones.darkWood,
  Tones.darkWood,
  Tones.wood,
  Tones.wood,
  Tones.lightWood,
];

/// Flickering fire, 14 wide, standing on [bottom].
void _paintFire(Art a, int x, int bottom, int step) {
  final heights = step == 0 ? [3, 6, 10, 7, 11, 5, 3] : [4, 8, 7, 11, 8, 6, 2];
  for (final (i, height) in heights.indexed) {
    a
      ..rect(x + i * 2, bottom - height, 2, height, Ink.orange[1])
      ..rect(
        x + i * 2,
        bottom - height * 2 ~/ 3,
        2,
        height * 2 ~/ 3,
        Ink.gold[3],
      )
      ..rect(x + i * 2, bottom - height ~/ 3, 2, height ~/ 3, Ink.gold[5]);
  }
}

// Lobby ----------------------------------------------------------------------

const lobbyLamps = [(54, 32), (114, 32)];

Art lobbyBack(int level, int step) {
  final a = Art(roomWidth, roomHeight);
  paintShell(
    a,
    RoomStyle(
      wall: _byLevel(level, [
        Ink.night[3],
        Ink.night[3],
        Ink.night[4],
        Ink.night[4],
        Ink.rose[2],
      ]),
      pattern: _byLevel(level, [
        Ink.night[2],
        Ink.night[4],
        Ink.night[3],
        Ink.night[5],
        Ink.rose[3],
      ]),
      trim: _trims[level - 1],
      floor: _floors[level - 1],
      panel: level >= 4 ? Tones.darkWood : null,
    ),
    _byLevel(level, [
      Wallpaper.bare,
      Wallpaper.stripes,
      Wallpaper.stripes,
      Wallpaper.diamonds,
      Wallpaper.flowers,
    ]),
  );

  // Fireplace.
  final stone = level < 4 ? Tones.stone : tone(Ink.gray, 4);
  a
    ..box(12, 6, 26, 36, stone)
    ..box(6, 46, 38, 34, stone)
    ..box(4, 42, 42, 5, level < 3 ? Tones.wood : Tones.lightWood);
  for (var y = 10; y < 40; y += 6) {
    a.rect(13 + (y % 4) * 3, y, 7, 1, stone.dark);
  }
  for (var y = 50; y < 78; y += 6) {
    a
      ..rect(7, y, 6, 1, stone.dark)
      ..rect(37, y + 2, 6, 1, stone.dark);
  }
  a
    ..rect(14, 56, 22, 24, Ink.outline)
    ..oval(14, 50, 22, 14, Ink.outline)
    ..rect(16, 77, 18, 3, Ink.wood[1])
    ..rect(17, 76, 16, 1, Ink.wood[3]);
  _paintFire(a, 18, 77, step);
  if (level >= 2) {
    // A clock on the mantel.
    a
      ..box(21, 34, 8, 8, Tones.gold)
      ..rect(23, 36, 4, 4, Ink.gray[6])
      ..rect(25, 36, 1, 2, Ink.outline);
  }
  if (level >= 3) {
    a
      ..rect(10, 38, 2, 4, Ink.gray[6])
      ..rect(37, 38, 2, 4, Ink.gray[6]);
  }
  if (level >= 4) paintPicture(a, 17, 14, 16, 15, 1);

  // Key rack behind the desk.
  if (level == 1) {
    a.box(70, 28, 26, 3, Tones.wood);
    for (var x = 73; x < 94; x += 6) {
      a.rect(x, 31, 1, 4, Ink.gold[1]);
    }
  } else {
    a
      ..box(66, 20, 36, 32, level < 4 ? Tones.wood : Tones.lightWood)
      ..rect(68, 22, 32, 28, Ink.wood[0]);
    for (var row = 0; row < 3; row++) {
      for (var column = 0; column < 4; column++) {
        final x = 69 + column * 8;
        final y = 23 + row * 9;
        a.rect(x, y, 6, 8, Ink.wood[1]);
        if ((row * 4 + column) % 5 < level) {
          a
            ..rect(x + 2, y + 1, 2, 2, Ink.gold[3])
            ..rect(x + 2, y + 3, 1, 4, Ink.gold[2]);
        } else {
          a.rect(x + 1, y + 4, 4, 3, Ink.gold[5]);
        }
      }
    }
  }
  if (level >= 5) {
    a
      ..shape([(76, 19), (84, 11), (92, 19)], Tones.gold)
      ..rect(83, 14, 2, 2, Ink.rose[4]);
  }

  for (final (x, y) in lobbyLamps) {
    paintWallLamp(a, x, y, level);
  }
  if (level == 1) {
    paintCobweb(a, 0, 6, 12);
    a
      // A crack and a patch where the paper has come off.
      ..path([(118, 7), (115, 13), (119, 18), (116, 24)], Ink.night[1])
      ..rect(106, 60, 12, 7, Ink.wood[2])
      ..rect(108, 58, 8, 11, Ink.wood[2]);
  }
  if (level >= 3) paintRug(a, 54, 66, level < 5 ? Tones.wine : Tones.red);
  if (level >= 2) paintPlant(a, 120, 82, level < 4 ? 8 : 12);
  paintStairs(a, _trims[level - 1]);
  paintOpening(a, _trims[level - 1], right: true);
  return a;
}

Art lobbyFront(int level) {
  final a = Art(roomWidth, roomHeight);
  final wood = level < 4 ? Tones.wood : Tones.lightWood;
  if (level == 1) {
    // Two crates and a plank have to do.
    a
      ..box(62, 78, 16, 15, Tones.wood)
      ..box(88, 78, 16, 15, Tones.wood)
      ..rect(64, 85, 12, 1, Ink.wood[2])
      ..rect(90, 85, 12, 1, Ink.wood[2])
      ..box(58, 74, 50, 4, Tones.lightWood);
  } else {
    a
      ..box(60, 76, 46, 17, wood)
      ..box(57, 72, 52, 5, level < 5 ? Tones.lightWood : Tones.gold);
    for (var x = 63; x < 100; x += 14) {
      a
        ..rect(x, 80, 11, 10, wood.dark)
        ..rect(x + 1, 81, 10, 9, wood.mid);
      if (level >= 4) a.rect(x + 4, 84, 3, 3, Ink.gold[3]);
    }
  }
  // The guest book and, in better times, a bell.
  a
    ..rect(64, 70, 10, 2, Ink.gray[6])
    ..rect(68, 70, 1, 2, Ink.gray[4])
    ..rect(63, 72, 12, 1, Ink.rose[2]);
  if (level >= 2) {
    a
      ..rect(97, 69, 5, 2, Ink.gold[3])
      ..rect(98, 68, 3, 1, Ink.gold[4])
      ..rect(96, 71, 7, 1, Ink.wood[1]);
  }
  a.outline(Ink.outline);
  return a;
}

Art lobbyLights(int step) {
  final a = Art(roomWidth, roomHeight);
  for (final (x, y) in lobbyLamps) {
    paintGlow(a, x, y + 1, 21);
  }
  paintGlow(a, 25, 70, 30);
  _paintFire(a, 18, 77, step);
  for (final (x, y) in lobbyLamps) {
    paintFlame(a, x, y);
  }
  return a;
}

// Bedrooms -------------------------------------------------------------------

/// The middle of each bed.
const bedCenters = [24, 64, 104];
const bedroomLamps = [(44, 40), (84, 40)];

Art bedroomsBack(int level) {
  final a = Art(roomWidth, roomHeight);
  paintShell(
    a,
    RoomStyle(
      wall: _byLevel(level, [
        Ink.blue[0],
        Ink.blue[0],
        Ink.blue[1],
        Ink.blue[1],
        Ink.purple[0],
      ]),
      pattern: _byLevel(level, [
        Ink.night[0],
        Ink.night[2],
        Ink.blue[0],
        Ink.blue[2],
        Ink.purple[1],
      ]),
      trim: _trims[level - 1],
      floor: _floors[level - 1],
      panel: level >= 5 ? Tones.darkWood : null,
    ),
    _byLevel(level, [
      Wallpaper.bare,
      Wallpaper.stripes,
      Wallpaper.flowers,
      Wallpaper.diamonds,
      Wallpaper.flowers,
    ]),
  );
  final curtain = _byLevel<Tone?>(level, [
    null,
    Tones.wine,
    Tones.wine,
    Tones.purple,
    Tones.red,
  ]);
  for (final x in [14, 94]) {
    paintWindow(
      a,
      x,
      15,
      20,
      24,
      _trims[level - 1],
      curtain: curtain,
      boarded: level == 1 && x == 94,
    );
  }
  if (level >= 3) paintPicture(a, 56, 18, 17, 14, level == 3 ? 0 : 2);

  for (final center in bedCenters) {
    _paintHeadboard(a, center, level);
  }
  for (final (x, y) in bedroomLamps) {
    paintWallLamp(a, x, y, level);
    if (level >= 2) {
      // A bedside table with a cup of tea.
      a
        ..box(x - 3, 68, 8, 13, Tones.darkWood)
        ..rect(x - 1, 73, 4, 1, Ink.gold[2])
        ..rect(x, 65, 3, 3, Ink.gray[6])
        ..px(x + 3, 66, Ink.gray[5]);
    }
  }
  if (level == 1) {
    paintCobweb(a, 159, 6, 14, mirror: true);
    a.path([(52, 7), (55, 14), (51, 20), (54, 27)], Ink.night[0]);
  }
  if (level >= 4) paintRug(a, 8, 114, Tones.navy);
  paintStairs(a, _trims[level - 1]);
  return a;
}

void _paintHeadboard(Art a, int center, int level) {
  final left = center - 15;
  switch (level) {
    case 1:
      // A row of planks.
      for (var i = 0; i < 5; i++) {
        a.box(left + i * 6, 54 + (i * 3) % 5, 6, 28, Tones.wood);
      }
    case 2 || 3:
      a
        ..box(left, 54, 30, 28, level == 2 ? Tones.wood : Tones.lightWood)
        ..rect(left + 3, 57, 24, 12, Ink.wood[2])
        ..box(left - 1, 51, 4, 31, Tones.wood)
        ..box(left + 27, 51, 4, 31, Tones.wood);
    default:
      final wood = level == 4 ? Tones.lightWood : Tones.gold;
      a
        ..form(wood, (m) {
          m
            ..oval(left, 46, 30, 24, 1)
            ..rect(left, 58, 30, 24, 1);
        })
        ..form(level == 4 ? Tones.wine : Tones.purple, (m) {
          m
            ..oval(left + 3, 49, 24, 20, 1)
            ..rect(left + 3, 59, 24, 14, 1);
        })
        ..dots([(center - 6, 56), (center, 54), (center + 5, 56)], Ink.gold[3]);
  }
  // Pillow and mattress.
  a
    ..ball(center - 12, 61, 24, 12, Tones.cloth)
    ..rect(left, 72, 30, 10, Ink.gray[4]);
}

/// Only covers a sleeper: anyone walking passes in front of the beds.
Art bedroomsFront(int level) {
  final a = Art(roomWidth, roomHeight);
  final blankets = [Tones.wine, Tones.leaf, Tones.navy];
  for (final (index, center) in bedCenters.indexed) {
    final left = center - 15;
    final blanket = level == 1 ? tone(Ink.night, 5) : blankets[index];
    a
      ..box(left, 71, 30, 15, blanket)
      ..rect(left, 71, 30, 3, Ink.gray[6])
      ..rect(left, 74, 30, 1, Ink.gray[4]);
    if (level == 1) {
      // Patches.
      a
        ..rect(left + 4, 77, 5, 4, Ink.rose[3])
        ..rect(left + 19, 78, 6, 5, Ink.mint[1]);
    } else {
      for (var x = left + 3; x < left + 27; x += 6) {
        for (var y = 77; y < 85; y += 4) {
          a.rect(x + (y == 77 ? 0 : 3), y, 2, 2, blanket.light);
        }
      }
    }
    if (level >= 3) {
      a.box(left - 1, 82, 32, 5, level < 5 ? Tones.lightWood : Tones.gold);
    }
  }
  a.outline(Ink.outline);
  return a;
}

Art bedroomsLights() {
  final a = Art(roomWidth, roomHeight);
  for (final (x, y) in bedroomLamps) {
    paintGlow(a, x, y + 1, 21);
  }
  for (final (x, y) in bedroomLamps) {
    paintFlame(a, x, y);
  }
  return a;
}

// Kitchen --------------------------------------------------------------------

const kitchenLamps = [(66, 30), (128, 30)];

Art kitchenBack(int level, int step) {
  final a = Art(roomWidth, roomHeight);
  paintShell(
    a,
    RoomStyle(
      wall: _byLevel(level, [
        Ink.leaf[1],
        Ink.mint[0],
        Ink.mint[0],
        Ink.mint[0],
        Ink.blue[1],
      ]),
      pattern: _byLevel(level, [
        Ink.leaf[0],
        Ink.leaf[1],
        Ink.leaf[2],
        Ink.mint[1],
        Ink.blue[2],
      ]),
      trim: _trims[level - 1],
      floor: _byLevel(level, [
        Tones.darkWood,
        Tones.darkWood,
        Tones.stone,
        Tones.stone,
        tone(Ink.gray, 4),
      ]),
      panel: level == 3 ? Tones.wood : null,
    ),
    level == 1 ? Wallpaper.bare : Wallpaper.tiles,
  );

  // Stove with its pipe.
  final iron = level < 4 ? Tones.iron : Tones.wine;
  a
    ..box(28, 6, 6, 40, Tones.iron)
    ..rect(27, 24, 8, 2, Ink.gray[3])
    ..box(14, 50, 38, 32, iron)
    ..box(12, 47, 42, 5, level < 3 ? Tones.stone : Tones.brass)
    ..rect(20, 60, 24, 14, Ink.outline);
  _paintFire(a, 25, 73, step);
  for (var x = 22; x < 44; x += 4) {
    a.rect(x, 60, 1, 14, iron.mid);
  }
  a
    ..rect(17, 55, 3, 2, Ink.gold[2])
    ..rect(46, 55, 3, 2, Ink.gold[2])
    // Soup.
    ..box(34, 38, 14, 9, Tones.iron)
    ..rect(33, 38, 16, 2, Ink.gray[4])
    ..rect(16, 43, 9, 4, Ink.gray[1])
    ..rect(10, 43, 7, 1, Ink.wood[3]);
  for (final (x, y)
      in step == 0 ? [(38, 33), (43, 30)] : [(39, 30), (42, 34)]) {
    a.rect(x, y, 2, 2, Ink.gray[5]);
  }

  // Pots and herbs on a rail.
  a.rect(74, 14, 42, 1, Ink.gray[4]);
  for (var i = 0; i < level && i < 4; i++) {
    final x = 78 + i * 10;
    final metal = i.isEven ? Tones.brass : Tones.stone;
    a
      ..rect(x + 2, 15, 1, 4, Ink.gray[3])
      ..ball(x - 1, 19, 8, 7, metal);
  }
  if (level >= 2) {
    for (final x in [73, 116]) {
      a
        ..rect(x, 15, 1, 2, Ink.wood[3])
        ..shape([(x, 16), (x + 3, 25), (x - 3, 25)], Tones.leaf);
    }
  }

  // Cupboard, sink and shelves.
  if (level == 1) {
    a
      ..box(80, 60, 14, 22, Tones.wood)
      ..box(98, 66, 14, 16, Tones.wood)
      ..rect(82, 66, 10, 1, Ink.wood[2])
      ..rect(100, 72, 10, 1, Ink.wood[2]);
    paintCobweb(a, 0, 6, 12);
  } else {
    a
      ..box(72, 54, 48, 28, level < 4 ? Tones.wood : tone(Ink.night, 7))
      ..box(70, 51, 52, 4, level < 4 ? Tones.stone : Tones.cloth);
    for (var x = 75; x < 116; x += 15) {
      a
        ..rect(x, 58, 12, 1, Ink.wood[2])
        ..rect(x, 58, 1, 20, Ink.wood[2])
        ..rect(x + 9, 66, 2, 3, Ink.gold[3]);
    }
    a
      ..box(76, 32, 40, 3, Tones.wood)
      ..rect(79, 26, 4, 6, Ink.orange[2])
      ..rect(79, 25, 4, 1, Ink.gray[5])
      ..rect(86, 27, 4, 5, Ink.rose[4])
      ..rect(86, 26, 4, 1, Ink.gray[5])
      ..rect(93, 25, 4, 7, Ink.leaf[4])
      ..rect(93, 24, 4, 1, Ink.gray[5]);
    if (level >= 3) {
      for (var x = 101; x < 114; x += 5) {
        a.oval(x, 26, 6, 6, x.isEven ? Ink.gray[5] : Ink.blue[4]);
      }
    }
    // Bread and a tap.
    a
      ..ball(76, 45, 13, 7, Tones.orange)
      ..dots([(80, 46), (83, 46), (86, 47)], Ink.gold[4])
      ..path([(106, 50), (106, 44), (111, 44), (111, 47)], Ink.gray[5]);
  }
  for (final (x, y) in kitchenLamps) {
    paintWallLamp(a, x, y, level);
  }
  // Pantry.
  a
    ..box(132, 44, 20, 37, level < 4 ? Tones.wood : Tones.lightWood)
    ..rect(141, 46, 1, 34, Ink.wood[1])
    ..rect(138, 62, 2, 3, Ink.gold[3])
    ..rect(143, 62, 2, 3, Ink.gold[3]);
  if (level >= 3) paintPlant(a, 142, 44, 7);
  paintOpening(a, _trims[level - 1], right: false);
  paintOpening(a, _trims[level - 1], right: true);
  return a;
}

Art kitchenFront(int level) {
  final a = Art(roomWidth, roomHeight);
  final top = _byLevel(level, [
    Tones.wood,
    Tones.lightWood,
    Tones.lightWood,
    Tones.cloth,
    Tones.cloth,
  ]);
  a
    ..box(66, 80, 4, 14, Tones.wood)
    ..box(104, 80, 4, 14, Tones.wood)
    ..box(60, 76, 54, 5, top);
  if (level >= 4) {
    // A tablecloth with a scalloped edge.
    for (var x = 60; x < 114; x += 6) {
      a.ball(x, 78, 6, 6, level == 4 ? Tones.wine : Tones.red);
    }
    a.rect(60, 76, 54, 3, Ink.gray[6]);
  }
  a
    ..rect(66, 73, 8, 3, Ink.gray[5])
    ..rect(65, 72, 10, 1, Ink.gray[6]);
  if (level >= 2) {
    a
      ..ball(82, 68, 9, 8, Tones.mint)
      ..px(91, 70, Ink.mint[2])
      ..px(92, 69, Ink.mint[2])
      ..rect(85, 66, 3, 2, Ink.mint[1]);
  }
  if (level >= 3) {
    a
      ..rect(97, 73, 12, 3, Ink.gray[5])
      ..rect(99, 69, 8, 4, Ink.rose[5])
      ..rect(99, 69, 8, 1, Ink.gray[6])
      ..rect(102, 67, 2, 2, Ink.red[2]);
  }
  a.outline(Ink.outline);
  return a;
}

Art kitchenLights(int step) {
  final a = Art(roomWidth, roomHeight);
  for (final (x, y) in kitchenLamps) {
    paintGlow(a, x, y + 1, 21);
  }
  paintGlow(a, 32, 67, 24);
  // The bars of the grate stay dark in front of the fire.
  final fire = Art(roomWidth, roomHeight);
  _paintFire(fire, 25, 73, step);
  for (var x = 22; x < 44; x += 4) {
    fire.clear(x, 60, 1, 14);
  }
  a.draw(fire, 0, 0);
  for (final (x, y) in kitchenLamps) {
    paintFlame(a, x, y);
  }
  return a;
}
