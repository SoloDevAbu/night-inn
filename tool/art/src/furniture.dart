import 'art.dart';
import 'colors.dart';
import 'packs.dart';
import 'rooms/parts.dart';
import 'seasonal.dart';
import 'sheet.dart';

/// Decorations that the user can buy and place, also those in packs and
/// those of seasonal events. Sizes are whole tiles of 16.
/// The first group stands on the floor with its last row, the second hangs on
/// the wall. Every name can be used as a `Decoration` id.
List<Sprite> furnitureSprites() => [
  for (final MapEntry(key: name, value: item) in {
    ...floorPieces,
    ...wallPieces,
  }.entries)
    Sprite(name, [
      for (var frame = 0; frame < item.frames; frame++) item._draw(frame),
    ], frameMs: item.frames > 1 ? 300 : 0),
];

class Piece {
  const new(this.columns, this.rows, this.paint, {this.frames = 1});

  final int columns;
  final int rows;
  final int frames;
  final void Function(Art a, int frame) paint;

  Art _draw(int frame) {
    final a = Art(columns * 16, rows * 16);
    paint(a, frame);
    return a..outline(Ink.outline);
  }
}

void _armchair(Art a, Tone cloth) => a
  ..form(cloth, (m) {
    m
      ..oval(5, 2, 22, 20, 1)
      ..rect(5, 11, 22, 14, 1);
  }, shade: 2)
  ..box(2, 13, 7, 15, cloth)
  ..box(23, 13, 7, 15, cloth)
  ..box(8, 19, 16, 7, cloth)
  ..rect(4, 28, 3, 3, Ink.wood[2])
  ..rect(25, 28, 3, 3, Ink.wood[2])
  ..dots([(11, 8), (16, 7), (21, 8), (13, 13), (19, 13)], cloth.dark);

void _smallRug(Art a, Tone tone, int accent) {
  final w = a.width;
  a
    ..form(tone, (m) => m.oval(2, 6, w - 4, 9, 1))
    ..oval(6, 8, w - 12, 5, accent)
    ..oval(9, 9, w - 18, 3, tone.mid);
}

final Map<String, Piece> floorPieces = {
  'armchair_wine': Piece(2, 2, (a, _) => _armchair(a, Tones.wine)),
  'armchair_moss': Piece(2, 2, (a, _) => _armchair(a, Tones.leaf)),
  'bat_perch': Piece(1, 3, (a, frame) {
    a
      ..rect(7, 8, 2, 36, Ink.wood[3])
      ..box(3, 44, 10, 3, Tones.wood)
      ..rect(1, 7, 14, 2, Ink.wood[4])
      ..shape([
        (8, 9),
        (3, 11),
        (5, 20),
        (8, 22),
        (11, 20),
        (13, 11),
      ], Tones.grape)
      ..ball(5, 17, 6, 6, Tones.grape)
      ..rect(frame == 0 ? 6 : 7, 20, 1, 1, Ink.gold[4])
      ..rect(9, 20, 1, 1, Ink.gold[4]);
  }, frames: 2),
  'bookcase': Piece(2, 3, (a, _) {
    a
      ..box(2, 2, 28, 45, Tones.wood)
      ..rect(5, 5, 22, 39, Ink.wood[0]);
    for (final (i, y) in [16, 28, 40].indexed) {
      paintBooks(a, 5, y, i == 1 ? 14 : 22, i * 4 + 1);
      a.rect(5, y, 22, 2, Ink.wood[4]);
    }
    a
      ..ball(20, 22, 6, 6, Tones.bone)
      ..dots([(22, 24), (24, 24)], Ink.outline);
  }),
  'candelabra': Piece(1, 3, (a, frame) {
    a
      ..rect(7, 14, 2, 30, Ink.gold[2])
      ..box(3, 44, 10, 3, Tones.brass)
      ..path([(2, 13), (2, 18), (7, 21), (13, 18), (13, 13)], Ink.gold[3]);
    for (final (i, x) in [2, 7, 13].indexed) {
      a
        ..rect(x - 1, 9, 3, 5, Ink.gray[6])
        ..rect(x, 5, 1, 4, Ink.gold[3])
        ..px(x, 5 - (i + frame) % 2, Ink.gold[4]);
    }
  }, frames: 2),
  'cat_basket': Piece(2, 1, (a, frame) {
    a
      ..form(Tones.black, (m) {
        m
          ..oval(6, 3 - frame, 19, 11 + frame, 1)
          ..poly([(18, 5), (19, 1), (22, 5)], 1)
          ..poly([(22, 5), (25, 1), (25, 7)], 1);
      })
      ..rect(19, 7, 2, 1, Ink.gold[4])
      ..rect(23, 7, 2, 1, Ink.gold[4])
      ..form(Tones.lightWood, (m) {
        m.poly([(3, 9), (29, 9), (26, 15), (6, 15)], 1);
      })
      ..rect(5, 11, 22, 1, Ink.wood[2]);
  }, frames: 2),
  'coat_stand': Piece(1, 3, (a, _) {
    a
      ..rect(7, 3, 2, 41, Ink.wood[3])
      ..form(
        Tones.wood,
        (m) => m.path([(3, 46), (7, 42), (12, 46)], 1, thick: 2),
      )
      ..path([(2, 5), (4, 8), (12, 8), (14, 5)], Ink.wood[4])
      ..shape([(3, 9), (8, 9), (9, 30), (1, 30)], Tones.navy)
      ..box(9, 5, 6, 4, Tones.black)
      ..rect(8, 9, 7, 1, Ink.night[4]);
  }),
  'coffin_bed': Piece(3, 2, (a, _) {
    a
      ..shape(
        [(3, 14), (12, 10), (40, 12), (45, 16), (45, 31), (3, 31)],
        Tones.darkWood,
        shade: 2,
      )
      ..form(Tones.cloth, (m) => m.oval(6, 11, 13, 9, 1))
      ..box(16, 14, 27, 9, Tones.purple)
      ..rect(16, 14, 3, 9, Ink.gray[6])
      ..rect(8, 24, 8, 2, Ink.gold[3])
      ..rect(33, 24, 8, 2, Ink.gold[3]);
  }),
  'crystal_cluster': Piece(1, 2, (a, frame) {
    a
      ..shape([(6, 30), (5, 12), (8, 5), (11, 12), (10, 30)], Tones.purple)
      ..shape([(2, 30), (1, 21), (3, 17), (6, 21), (6, 30)], Tones.mint)
      ..shape([(10, 30), (10, 20), (13, 15), (15, 20), (14, 30)], Tones.blue)
      ..px(8, 10 + frame * 4, Ink.gray[6])
      ..px(13, 22 - frame * 3, Ink.gray[6]);
  }, frames: 2),
  'fish_tank': Piece(2, 2, (a, frame) {
    a
      ..box(3, 21, 26, 10, Tones.wood)
      ..rect(6, 24, 20, 1, Ink.wood[2])
      ..box(2, 4, 28, 17, Tones.sky)
      ..rect(4, 8, 24, 12, Ink.blue[2])
      ..rect(4, 18, 24, 2, Ink.gold[4])
      ..rect(8, 12, 1, 6, Ink.leaf[4])
      ..rect(10, 14, 1, 4, Ink.leaf[3])
      // The fish is a skeleton and seems happy about it.
      ..rect(15 + frame * 2, 12, 7, 1, Ink.gray[6])
      ..rect(16 + frame * 2, 11, 1, 3, Ink.gray[6])
      ..rect(18 + frame * 2, 11, 1, 3, Ink.gray[6])
      ..rect(21 + frame * 2, 11, 3, 3, Ink.gray[6])
      ..px(22 + frame * 2, 12, Ink.outline)
      ..rect(14 + frame * 2, 11, 1, 3, Ink.gray[6])
      ..px(25, 10 - frame, Ink.blue[5]);
  }, frames: 2),
  'flower_barrow': Piece(2, 2, (a, _) {
    a
      ..shape([(4, 17), (26, 17), (23, 26), (7, 26)], Tones.lightWood)
      ..line(25, 18, 30, 15, Ink.wood[3], thick: 2)
      ..ball(5, 23, 8, 8, Tones.iron)
      ..rect(22, 25, 2, 6, Ink.wood[3]);
    for (final (i, x) in [7, 12, 17, 22].indexed) {
      a
        ..rect(x, 11 + i % 2 * 2, 1, 6, Ink.leaf[3])
        ..ball(
          x - 2,
          6 + i % 2 * 3,
          6,
          6,
          [Tones.rose, Tones.gold, Tones.purple, Tones.red][i],
        );
    }
  }),
  'four_poster_bed': Piece(4, 4, (a, _) {
    a
      ..box(5, 28, 54, 26, Tones.darkWood)
      ..ball(9, 32, 20, 11, Tones.cloth)
      ..ball(34, 32, 20, 11, Tones.cloth)
      ..box(4, 41, 56, 18, Tones.wine, shade: 2)
      ..rect(4, 41, 56, 4, Ink.gray[6])
      ..shape([(6, 8), (18, 8), (10, 26), (10, 40), (6, 40)], Tones.purple)
      ..shape([(58, 8), (46, 8), (54, 26), (54, 40), (58, 40)], Tones.purple)
      ..box(2, 6, 4, 57, Tones.gold)
      ..box(58, 6, 4, 57, Tones.gold)
      ..box(1, 3, 62, 6, Tones.purple);
    for (var x = 3; x < 60; x += 6) {
      a.ball(x, 7, 6, 5, Tones.purple);
    }
    for (var x = 10; x < 56; x += 9) {
      a.rect(x, 50 + x % 2 * 3, 3, 3, Ink.gold[3]);
    }
  }),
  'garden_gnome': Piece(1, 2, (a, _) {
    a
      ..box(4, 20, 8, 10, Tones.leaf)
      ..ball(4, 13, 8, 8, Tones.skin)
      ..shape([(3, 18), (13, 18), (8, 26)], Tones.cloth)
      ..shape([(3, 15), (8, 3), (13, 15)], Tones.red)
      ..dots([(6, 16), (9, 16)], Ink.outline);
  }),
  'globe': Piece(1, 2, (a, frame) {
    a
      ..rect(7, 22, 2, 6, Ink.gold[2])
      ..box(3, 28, 10, 3, Tones.wood)
      ..ball(2, 9, 12, 12, Tones.blue)
      ..rect(4 + frame, 12, 4, 3, Ink.leaf[4])
      ..rect(7 + frame, 16, 3, 3, Ink.leaf[4])
      ..path([(13, 8), (15, 15), (12, 21), (8, 23)], Ink.gold[3]);
  }, frames: 2),
  'gramophone': Piece(2, 2, (a, frame) {
    a
      ..box(6, 21, 20, 10, Tones.wood)
      ..rect(9, 25, 14, 2, Ink.gold[2])
      ..ball(8, 18, 16, 4, Tones.black)
      ..path([(20, 19), (23, 15), (18, 12)], Ink.gold[2], thick: 2)
      ..form(Tones.gold, (m) {
        m.poly([(19, 14), (5, 3), (2, 9), (4, 16)], 1);
      })
      ..oval(2, 4, 5, 12, Ink.gold[1]);
    if (frame == 1) a.dots([(12, 3), (13, 2), (13, 3), (13, 4)], Ink.gray[6]);
  }, frames: 2),
  'grandfather_clock': Piece(1, 4, (a, frame) {
    a
      ..box(2, 18, 12, 45, Tones.wood, shade: 2)
      ..form(Tones.lightWood, (m) {
        m
          ..oval(1, 2, 14, 14, 1)
          ..rect(1, 9, 14, 10, 1);
      })
      ..oval(3, 6, 10, 10, Ink.gold[5])
      ..rect(8, 7, 1, 4, Ink.outline)
      ..rect(8, 10, 3, 1, Ink.outline)
      ..rect(4, 23, 8, 26, Ink.wood[0])
      ..rect(8, 23, 1, 18, Ink.gold[2])
      ..ball(frame == 0 ? 5 : 7, 40, 5, 5, Tones.gold);
  }, frames: 2),
  'jack_o_lantern': Piece(1, 1, (a, frame) {
    final light = frame == 0 ? Ink.gold[4] : Ink.gold[3];
    a
      ..ball(1, 4, 14, 11, Tones.orange)
      ..rect(7, 1, 2, 3, Ink.leaf[3])
      ..poly([(4, 9), (5, 6), (7, 9)], light)
      ..poly([(9, 9), (11, 6), (12, 9)], light)
      ..rect(4, 11, 8, 2, light)
      ..px(6, 11, Ink.orange[1])
      ..px(10, 12, Ink.orange[1]);
  }, frames: 2),
  'long_table': Piece(3, 2, (a, _) {
    a
      ..box(5, 18, 4, 13, Tones.wood)
      ..box(39, 18, 4, 13, Tones.wood)
      ..box(2, 14, 44, 5, Tones.lightWood)
      ..rect(16, 14, 16, 8, Ink.rose[3])
      ..rect(16, 21, 16, 1, Ink.gold[3])
      ..box(22, 8, 4, 6, Tones.gold)
      ..ball(20, 4, 4, 4, Tones.red)
      ..ball(24, 4, 4, 4, Tones.lime)
      ..rect(7, 12, 7, 2, Ink.gray[5])
      ..rect(34, 12, 7, 2, Ink.gray[5]);
  }),
  'mushroom_stool': Piece(1, 1, (a, _) {
    a
      ..box(5, 7, 6, 8, Tones.bone)
      ..form(Tones.red, (m) {
        m
          ..oval(1, 1, 14, 13, 1)
          ..rect(0, 8, 16, 8, 0);
      })
      ..rect(4, 4, 2, 2, Ink.gray[6])
      ..rect(9, 3, 2, 2, Ink.gray[6])
      ..rect(12, 6, 1, 1, Ink.gray[6]);
  }),
  'piano': Piece(3, 3, (a, _) {
    a
      ..box(3, 12, 42, 34, Tones.black, shade: 2)
      ..box(1, 9, 46, 4, Tones.black)
      ..rect(12, 16, 24, 9, Ink.gold[1])
      ..rect(13, 17, 22, 7, Ink.night[1])
      ..rect(19, 17, 9, 7, Ink.gray[6])
      ..rect(21, 19, 5, 1, Ink.gray[3])
      ..rect(21, 21, 5, 1, Ink.gray[3])
      ..box(2, 28, 44, 5, Tones.cloth)
      ..rect(8, 4, 2, 5, Ink.gray[6])
      ..rect(8, 2, 2, 2, Ink.gold[3])
      ..rect(22, 42, 4, 2, Ink.gold[2]);
    for (var x = 5; x < 44; x += 3) {
      a
        ..rect(x, 29, 1, 4, Ink.gray[4])
        ..rect(x, 28, 2, 2, Ink.outline);
    }
  }),
  'potted_fern': Piece(1, 2, (a, _) => paintPlant(a, 7, 30, 13)),
  'potted_nibbler': Piece(1, 2, (a, frame) {
    // A plant that would like a biscuit.
    a
      ..shape([(3, 23), (13, 23), (11, 30), (5, 30)], Tones.orange)
      ..rect(7, 14, 2, 9, Ink.leaf[3])
      ..line(8, 21, 3, 18, Ink.leaf[4])
      ..line(8, 21, 13, 18, Ink.leaf[4])
      ..ball(2, 3, 12, 12, Tones.rose)
      ..dots([(5, 5), (9, 5), (11, 7)], Ink.rose[6])
      ..rect(3, 9, 11, 1 + frame * 2, Ink.outline)
      ..dots([(5, 9), (8, 9), (11, 9)], Ink.gray[6]);
  }, frames: 2),
  'rocking_chair': Piece(2, 3, (a, _) {
    a
      ..form(Tones.lightWood, (m) {
        m
          ..path([(3, 43), (9, 46), (22, 46), (29, 42)], 1, thick: 2)
          ..rect(8, 32, 2, 13, 1)
          ..rect(22, 32, 2, 13, 1)
          ..rect(6, 30, 20, 3, 1)
          ..path([(8, 30), (4, 8)], 1, thick: 2)
          ..path([(14, 30), (12, 8)], 1, thick: 2)
          ..rect(4, 6, 11, 3, 1)
          ..rect(12, 22, 14, 2, 1)
          ..rect(23, 23, 2, 8, 1);
      })
      ..box(9, 27, 16, 4, Tones.mint);
  }),
  'round_rug': Piece(3, 1, (a, _) => _smallRug(a, Tones.wine, Ink.gold[2])),
  'star_rug': Piece(3, 1, (a, _) {
    _smallRug(a, Tones.navy, Ink.blue[0]);
    a.dots([
      (12, 10),
      (24, 9),
      (24, 10),
      (23, 10),
      (25, 10),
      (24, 11),
      (35, 10),
    ], Ink.gold[4]);
  }),
  'sofa_plum': Piece(3, 2, (a, _) {
    a
      ..box(5, 5, 38, 20, Tones.purple, shade: 2)
      ..rect(24, 6, 1, 13, Ink.purple[1])
      ..box(2, 12, 7, 16, Tones.purple)
      ..box(39, 12, 7, 16, Tones.purple)
      ..box(9, 18, 15, 8, Tones.purple)
      ..box(24, 18, 15, 8, Tones.purple)
      ..box(11, 11, 9, 8, Tones.gold)
      ..rect(5, 28, 3, 3, Ink.wood[2])
      ..rect(40, 28, 3, 3, Ink.wood[2]);
  }),
  'stone_fountain': Piece(3, 3, (a, frame) {
    a
      ..ball(3, 32, 42, 14, Tones.stone, shade: 2)
      ..oval(6, 33, 36, 8, Ink.blue[2])
      ..box(20, 18, 8, 19, Tones.stone)
      ..ball(12, 14, 24, 7, Tones.stone)
      ..rect(23, 4, 2, 11, Ink.blue[5])
      ..path([(24, 5), (15, 8), (12, 18), (11, 34)], Ink.blue[4])
      ..path([(24, 5), (33, 8), (36, 18), (37, 34)], Ink.blue[4])
      ..rect(9 + frame * 2, 36, 6, 1, Ink.blue[4])
      ..rect(31 - frame * 2, 37, 6, 1, Ink.blue[4]);
  }, frames: 2),
  'suit_of_armor': Piece(1, 3, (a, _) {
    a
      ..box(4, 32, 3, 13, Tones.stone)
      ..box(9, 32, 3, 13, Tones.stone)
      ..box(3, 44, 5, 3, Tones.stone)
      ..box(9, 44, 5, 3, Tones.stone)
      ..box(3, 16, 10, 16, tone(Ink.gray, 4), shade: 2)
      ..box(1, 17, 3, 13, Tones.stone)
      ..form(tone(Ink.gray, 4), (m) => m.oval(3, 5, 10, 11, 1))
      ..rect(5, 9, 7, 2, Ink.outline)
      ..rect(7, 2, 3, 4, Ink.red[2])
      ..rect(14, 8, 1, 38, Ink.wood[3])
      ..poly([(13, 9), (15, 2), (16, 9)], Ink.gray[5]);
  }),
  'tea_table': Piece(2, 2, (a, frame) {
    a
      ..rect(15, 20, 3, 9, Ink.wood[3])
      ..box(9, 28, 15, 3, Tones.wood)
      ..ball(3, 15, 26, 6, Tones.lightWood)
      ..ball(9, 8, 10, 8, Tones.sky)
      ..rect(12, 6, 4, 2, Ink.blue[3])
      ..path([(18, 12), (21, 9)], Ink.blue[4])
      ..rect(22, 13, 5, 4, Ink.gray[6])
      ..rect(21, 4 - frame, 1, 3, Ink.gray[5]);
  }, frames: 2),
  'treasure_chest': Piece(2, 2, (a, frame) {
    a
      ..form(Tones.wood, (m) => m.poly([(3, 14), (6, 4), (26, 4), (29, 14)], 1))
      ..ball(5, 11, 22, 9, Tones.gold)
      ..dots([(9, 12), (15 + frame * 3, 11), (21, 13)], Ink.gray[6])
      ..rect(12, 13, 2, 2, Ink.red[2])
      ..box(3, 17, 26, 14, Tones.wood, shade: 2)
      ..rect(3, 17, 26, 2, Ink.gold[2])
      ..rect(6, 17, 2, 14, Ink.gold[2])
      ..rect(24, 17, 2, 14, Ink.gold[2])
      ..box(14, 18, 5, 6, Tones.gold)
      ..rect(16, 20, 1, 2, Ink.outline);
  }, frames: 2),
  'witch_cauldron': Piece(2, 2, (a, frame) {
    a
      ..rect(7, 26, 3, 5, Ink.night[2])
      ..rect(22, 26, 3, 5, Ink.night[2])
      ..ball(4, 10, 24, 19, Tones.black, shade: 2)
      ..box(2, 9, 28, 4, Tones.black)
      ..rect(5, 8, 22, 2, Ink.leaf[4])
      ..ball(8 + frame * 3, 4, 5, 5, Tones.lime)
      ..ball(19 - frame, 5 - frame, 4, 4, Tones.lime)
      ..rect(7, 17, 1, 5, Ink.night[5]);
  }, frames: 2),
  ...packFloorPieces,
  ...seasonalFloorPieces,
};

final Map<String, Piece> wallPieces = {
  'bat_garland': Piece(3, 1, (a, frame) {
    a.path([(0, 3), (12, 7), (24, 8), (36, 7), (47, 3)], Ink.gray[4]);
    for (final (i, x) in [8, 21, 34].indexed) {
      final y = 8 + (i == 1 ? 1 : 0);
      a.rows(
        x,
        y + (i + frame) % 2,
        ['#..#.#..#', '#########', '.#######.', '..#.#.#..'],
        {'#': Ink.purple[2]},
      );
    }
  }, frames: 2),
  'cuckoo_clock': Piece(1, 2, (a, frame) {
    a
      ..shape([(1, 10), (8, 2), (15, 10)], Tones.red)
      ..box(3, 9, 10, 12, Tones.wood)
      ..ball(4, 11, 8, 8, Tones.bone)
      ..rect(8, 12, 1, 3, Ink.outline)
      ..rect(8, 14, 2, 1, Ink.outline)
      ..rect(5, 21, 1, 7 + frame, Ink.gray[4])
      ..rect(10, 21, 1, 8 - frame, Ink.gray[4])
      ..rect(4, 27 + frame, 3, 3, Ink.leaf[3])
      ..rect(9, 28 - frame, 3, 3, Ink.leaf[3]);
  }, frames: 2),
  'fairy_lights': Piece(3, 1, (a, frame) {
    a.path([(0, 2), (11, 7), (23, 9), (36, 7), (47, 2)], Ink.leaf[2]);
    for (final (i, (x, y)) in [
      (3, 4),
      (10, 7),
      (17, 9),
      (24, 10),
      (31, 9),
      (38, 7),
      (44, 4),
    ].indexed) {
      final on = (i + frame).isEven;
      a.rect(
        x,
        y,
        2,
        3,
        [
          if (on) Ink.gold[4] else Ink.gold[2],
          if (on) Ink.rose[5] else Ink.rose[4],
          if (on) Ink.mint[3] else Ink.mint[1],
        ][i % 3],
      );
    }
  }, frames: 2),
  'ghost_portrait': Piece(2, 2, (a, frame) {
    a
      ..box(3, 2, 26, 28, Tones.gold, shade: 2)
      ..rect(6, 5, 20, 22, Ink.leaf[1])
      ..form(Tones.ghost, (m) {
        m
          ..oval(10, 8, 12, 14, 1)
          ..rect(10, 15, 12, 12, 1);
      })
      // The eyes follow you.
      ..rect(12 + frame * 2, 14, 2, 2, Ink.outline)
      ..rect(17 + frame * 2, 14, 2, 2, Ink.outline);
    _bowTie(a, 16, 21);
  }, frames: 2),
  'hanging_ivy': Piece(2, 2, (a, _) {
    a
      ..box(9, 3, 14, 7, Tones.lightWood)
      ..form(Tones.leaf, (m) {
        for (final (x, length) in [(7, 18), (12, 11), (17, 22), (23, 15)]) {
          for (var y = 7; y < 7 + length; y += 4) {
            m.rect(x + (y ~/ 4) % 2, y, 4, 3, 1);
          }
        }
        m.oval(6, 5, 21, 8, 1);
      });
  }),
  'moon_mirror': Piece(2, 2, (a, frame) {
    a
      ..ball(2, 1, 28, 29, Tones.gold, shade: 2)
      ..oval(5, 4, 22, 23, Ink.blue[4])
      ..poly([
        (9 + frame * 4, 21),
        (17 + frame * 4, 7),
        (20 + frame * 4, 7),
        (12 + frame * 4, 21),
      ], Ink.blue[5]);
  }, frames: 2),
  'mounted_broom': Piece(3, 1, (a, _) {
    a
      ..line(3, 6, 32, 9, Ink.wood[4], thick: 2)
      ..shape([(30, 7), (45, 3), (46, 14), (30, 12)], Tones.brass)
      ..rect(31, 7, 2, 5, Ink.rose[3])
      ..rect(9, 3, 2, 5, Ink.gray[4])
      ..rect(24, 5, 2, 5, Ink.gray[4]);
  }),
  'spell_shelf': Piece(2, 2, (a, frame) {
    a
      ..box(1, 25, 30, 4, Tones.wood)
      ..ball(3, 16, 9, 9, Tones.purple)
      ..rect(6, 12, 3, 5, Ink.purple[3])
      ..box(14, 14, 5, 11, Tones.mint)
      ..rect(15, 12, 3, 2, Ink.wood[4])
      ..ball(21, 17, 8, 8, Tones.bone)
      ..dots([(23, 20), (26, 20)], Ink.outline)
      ..px(7, 9 - frame * 2, Ink.purple[3])
      ..px(16, 17 + frame * 3, Ink.gray[6]);
  }, frames: 2),
  'star_banner': Piece(1, 2, (a, _) {
    a
      ..rect(1, 2, 14, 2, Ink.gold[3])
      ..shape([(2, 4), (14, 4), (14, 29), (8, 24), (2, 29)], Tones.navy)
      ..rect(7, 9, 2, 8, Ink.gold[3])
      ..rect(4, 12, 8, 2, Ink.gold[3])
      ..rect(6, 11, 4, 4, Ink.gold[4]);
  }),
  'web_hammock': Piece(3, 2, (a, frame) {
    a
      ..form(Tones.cloth, (m) {
        m
          ..path(
            [
              (1, 3),
              (12, 15 + frame),
              (24, 18 + frame),
              (35, 15 + frame),
              (46, 3),
            ],
            1,
            thick: 2,
          )
          ..poly([(7, 11), (41, 11), (33, 22 + frame), (15, 22 + frame)], 1)
          ..rect(10, 8, 28, 5, 0);
      })
      ..path([(1, 3), (14, 12), (24, 13), (34, 12), (46, 3)], Ink.gray[5])
      ..ball(20, 9 + frame, 9, 8, Tones.night)
      ..dots([(23, 12 + frame), (26, 12 + frame)], Ink.gold[4]);
  }, frames: 2),
  ...packWallPieces,
  ...seasonalWallPieces,
};

void _bowTie(Art a, int x, int y) => a
  ..poly([(x - 4, y - 2), (x, y), (x - 4, y + 3)], Ink.red[2])
  ..poly([(x + 5, y - 2), (x + 1, y), (x + 5, y + 3)], Ink.red[2])
  ..rect(x, y, 1, 1, Ink.outline);
