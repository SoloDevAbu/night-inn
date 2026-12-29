import 'colors.dart';
import 'furniture.dart';
import 'rooms/parts.dart';

/// The pieces of the decoration packs, sorted into packs by
/// assets/content/packs/decorations.json.
final Map<String, Piece> packFloorPieces = {
  // Midnight Library.
  'book_tower': Piece(1, 2, (a, _) {
    for (final (i, tone) in [
      Tones.wine,
      Tones.leaf,
      Tones.navy,
      Tones.brass,
      Tones.purple,
    ].indexed) {
      final x = const [2, 1, 3, 2, 3][i];
      final y = 27 - i * 4;
      a
        ..box(x, y, 11, 4, tone)
        ..rect(x + 8, y + 1, 3, 2, Ink.gray[6]);
    }
    // A mouse has fallen asleep on the last page.
    a
      ..ball(4, 6, 8, 6, Tones.stone)
      ..ball(9, 5, 3, 3, Tones.pink)
      ..px(11, 9, Ink.outline)
      ..px(12, 10, Ink.rose[5])
      ..path([(4, 10), (2, 9), (2, 7)], Ink.rose[4]);
  }),
  'library_ladder': Piece(3, 4, (a, _) {
    a
      ..box(2, 2, 40, 61, Tones.darkWood)
      ..rect(5, 6, 34, 54, Ink.wood[0])
      ..rect(1, 2, 42, 2, Ink.wood[4]);
    for (final (i, y) in [18, 32, 46, 59].indexed) {
      paintBooks(a, 6, y, i == 2 ? 20 : 32, i * 3 + 2);
      a.rect(5, y, 34, 2, Ink.wood[3]);
    }
    a
      ..ball(29, 38, 8, 8, Tones.blue)
      ..rect(31, 40, 2, 2, Ink.leaf[4])
      ..rect(1, 9, 42, 1, Ink.gold[2])
      ..form(Tones.lightWood, (m) {
        m
          ..path([(27, 9), (36, 61)], 1, thick: 2)
          ..path([(36, 9), (45, 61)], 1, thick: 2);
        for (var y = 16; y < 60; y += 8) {
          final x = 27 + (y - 9) * 9 ~/ 53;
          m.rect(x, y, 10, 2, 1);
        }
      });
  }),
  'owl_lamp': Piece(1, 2, (a, frame) {
    a
      ..rect(7, 25, 2, 4, Ink.gold[2])
      ..box(3, 28, 10, 3, Tones.brass)
      ..form(Tones.gold, (m) {
        m
          ..oval(2, 7, 12, 19, 1)
          ..poly([(2, 5), (6, 9), (3, 12)], 1)
          ..poly([(14, 5), (10, 9), (13, 12)], 1);
      })
      ..oval(5, 17, 6, 8, Ink.gold[5]);
    for (final x in [3, 9]) {
      a.oval(x, 10, 5, 5, Ink.gold[5]);
      if (frame == 0) {
        a.rect(x + 2, 12, 1, 2, Ink.outline);
      } else {
        a.rect(x + 1, 12, 3, 1, Ink.gold[1]);
      }
    }
    a
      ..rect(7, 14, 2, 2, Ink.orange[1])
      ..dots([(6, 19), (9, 19), (7, 21), (8, 23)], Ink.gold[2]);
  }, frames: 2),
  'writing_desk': Piece(3, 2, (a, frame) {
    a
      ..box(4, 17, 13, 14, Tones.wood)
      ..box(39, 17, 5, 14, Tones.wood)
      ..rect(6, 20, 9, 4, Ink.wood[2])
      ..rect(6, 26, 9, 4, Ink.wood[2])
      ..rect(10, 21, 2, 1, Ink.gold[3])
      ..rect(10, 27, 2, 1, Ink.gold[3])
      ..box(2, 14, 44, 4, Tones.lightWood)
      // A letter that nobody has finished.
      ..poly([(16, 14), (20, 11), (32, 11), (29, 14)], Ink.gray[6])
      ..rect(21, 12, 6, 1, Ink.gray[4])
      ..box(34, 10, 5, 4, Tones.navy)
      ..path([(37, 10), (41, 2)], Ink.gray[6], thick: 2)
      ..px(37, 9, Ink.gray[3])
      ..rect(7, 12, 6, 2, Ink.gold[2])
      ..rect(9, 7, 3, 5, Ink.gray[6])
      ..rect(10, 4 - frame, 1, 3 + frame, Ink.gold[3])
      ..px(10, 5, Ink.gold[5]);
  }, frames: 2),
  // Phantom Carnival.
  'balloon_bunch': Piece(1, 3, (a, frame) {
    a
      ..path([(5, 14), (7, 30), (7, 42)], Ink.gray[4])
      ..path([(11, 11), (8, 30), (8, 42)], Ink.gray[4])
      ..path([(7, 24), (8, 32)], Ink.gray[4])
      ..box(4, 41, 8, 6, Tones.stone)
      ..rect(7, 39, 2, 2, Ink.gray[5])
      ..ball(8, 2 + frame, 8, 10, Tones.purple)
      ..ball(0, 4 - frame, 9, 11, Tones.red)
      ..ball(3, 13, 10, 12, Tones.ghost)
      ..rect(5, 17, 2, 2, Ink.outline)
      ..rect(9, 17, 2, 2, Ink.outline)
      ..rect(7, 20, 2, 2, Ink.rose[4])
      ..px(2, 7 - frame, Ink.red[3])
      ..px(11, 4 + frame, Ink.gray[6]);
  }, frames: 2),
  'ghost_carousel': Piece(3, 3, (a, frame) {
    final y = frame;
    a
      ..rect(22, 1, 3, 43, Ink.gold[3])
      ..rect(24, 1, 1, 43, Ink.gold[1])
      ..ball(20, 0, 7, 6, Tones.gold)
      ..box(8, 43, 32, 4, Tones.wine)
      ..rect(10, 44, 28, 1, Ink.gold[3])
      ..form(Tones.ghost, (m) {
        m
          ..oval(9, 18 + y, 27, 13, 1)
          ..poly([
            (28, 23 + y),
            (33, 9 + y),
            (38, 8 + y),
            (45, 14 + y),
            (43, 18 + y),
            (37, 17 + y),
            (35, 27 + y),
          ], 1)
          ..poly([(34, 10 + y), (35, 5 + y), (38, 9 + y)], 1)
          ..path([(31, 28 + y), (38, 32 + y), (35, 38 + y)], 1, thick: 3)
          ..path([(12, 27 + y), (8, 33 + y), (12, 38 + y)], 1, thick: 3);
      })
      ..form(Tones.purple, (m) {
        m
          ..path([(33, 8 + y), (29, 13 + y), (27, 20 + y)], 1, thick: 3)
          ..path([(10, 21 + y), (4, 23 + y), (3, 31 + y)], 1, thick: 3);
      })
      ..box(17, 17 + y, 11, 8, Tones.red)
      ..rect(17, 24 + y, 11, 1, Ink.gold[3])
      ..rect(22, 13 + y, 3, 5, Ink.gold[3])
      ..rect(39, 12 + y, 2, 2, Ink.outline)
      ..path([(37, 17 + y), (40, 15 + y), (43, 17 + y)], Ink.gold[2]);
  }, frames: 2),
  'popcorn_cart': Piece(2, 3, (a, frame) {
    a
      ..rect(4, 12, 2, 18, Ink.gold[2])
      ..rect(26, 12, 2, 18, Ink.gold[2])
      ..rect(6, 12, 20, 16, Ink.blue[1]);
    for (final (x, y) in [
      (6, 23), (10, 21), (14, 22), (18, 20), (21, 23), (12, 24), (17, 24), //
    ]) {
      a.ball(x, y, 6, 6, Tones.bone);
    }
    a
      ..rect(10 + frame * 7, 17 - frame * 2, 2, 2, Ink.gold[5])
      ..rect(18 - frame * 4, 15 + frame * 2, 2, 2, Ink.gray[6])
      ..rect(7, 14, 1, 6, Ink.blue[4])
      ..box(2, 28, 28, 11, Tones.red, shade: 2)
      ..rect(4, 32, 24, 4, Ink.gold[4])
      ..ball(3, 36, 11, 11, Tones.gold)
      ..ball(18, 36, 11, 11, Tones.gold)
      ..oval(6, 39, 5, 5, Ink.wood[1])
      ..oval(21, 39, 5, 5, Ink.wood[1]);
    // The striped roof.
    for (var i = 0; i < 7; i++) {
      final color = i.isEven ? Ink.red[2] : Ink.gray[6];
      a
        ..rect(2 + i * 4, 6, 4, 7, color)
        ..rect(3 + i * 4, 13, 2, 1, color);
    }
    a
      ..rect(2, 5, 28, 1, Ink.gold[3])
      ..ball(13, 1, 6, 5, Tones.gold);
  }, frames: 2),
  'prize_bear': Piece(1, 2, (a, _) {
    a
      ..ball(1, 25, 7, 6, Tones.pink)
      ..ball(8, 25, 7, 6, Tones.pink)
      ..ball(2, 14, 12, 14, Tones.pink)
      ..ball(1, 3, 5, 5, Tones.pink)
      ..ball(10, 3, 5, 5, Tones.pink)
      ..ball(2, 4, 12, 11, Tones.pink)
      ..oval(5, 18, 6, 8, Ink.rose[6])
      // One button eye is missing.
      ..rect(5, 8, 2, 2, Ink.outline)
      ..dots([(9, 8), (11, 8), (10, 9), (9, 10), (11, 10)], Ink.rose[2])
      ..rect(7, 11, 2, 1, Ink.rose[2])
      ..rect(5, 15, 6, 1, Ink.purple[2])
      ..poly([(3, 14), (7, 16), (3, 18)], Ink.purple[2])
      ..poly([(13, 14), (9, 16), (13, 18)], Ink.purple[2]);
  }),
  // Moonlit Greenhouse.
  'glass_terrarium': Piece(2, 2, (a, frame) {
    a
      ..form(Tones.sky, (m) {
        m
          ..oval(3, 4, 26, 24, 1)
          ..rect(3, 16, 26, 11, 1);
      })
      ..oval(5, 6, 22, 20, Ink.mint[0])
      ..rect(5, 16, 22, 8, Ink.mint[0])
      ..rect(5, 22, 22, 4, Ink.wood[1])
      ..ball(6, 18, 9, 6, Tones.leaf)
      ..ball(17, 19, 9, 5, Tones.darkLeaf)
      // A house for somebody very small.
      ..box(13, 15, 6, 8, Tones.bone)
      ..poly([(11, 16), (16, 10), (21, 16)], Ink.red[2])
      ..rect(15, 18, 2, 2, frame == 0 ? Ink.gold[3] : Ink.gold[4])
      ..rect(8, 9, 2, 5, Ink.blue[5])
      ..px(22, 11 + frame * 2, Ink.gold[4])
      ..px(9 + frame, 16 - frame, Ink.gold[4])
      ..ball(14, 1, 4, 4, Tones.brass)
      ..box(2, 26, 28, 5, Tones.wood);
  }, frames: 2),
  'lily_pond': Piece(3, 1, (a, frame) {
    a
      ..ball(1, 6, 46, 9, Tones.stone)
      ..oval(4, 7, 40, 6, Ink.blue[2])
      ..rect(12 + frame * 2, 11, 6, 1, Ink.blue[4])
      ..rect(33 - frame * 2, 9, 5, 1, Ink.blue[4])
      ..oval(7, 8, 9, 3, Ink.leaf[4])
      ..oval(22, 9, 12, 3, Ink.leaf[3])
      ..ball(9, 4, 5, 5, Tones.pink)
      ..px(11, 5, Ink.gold[4])
      ..ball(24, 4, 8, 6, Tones.lime)
      ..rect(24, 2, 3, 3, Ink.leaf[4])
      ..rect(29, 2, 3, 3, Ink.leaf[4]);
    if (frame == 0) {
      a.dots([(25, 3), (30, 3)], Ink.outline);
    }
    a.rect(26, 7, 4, 1, Ink.leaf[2]);
  }, frames: 2),
  'moonflower_pot': Piece(1, 3, (a, frame) {
    a
      ..path([(8, 38), (7, 28), (9, 20), (8, 12)], Ink.leaf[3], thick: 2)
      ..form(Tones.leaf, (m) {
        m
          ..poly([(8, 34), (1, 30), (2, 25), (8, 31)], 1)
          ..poly([(8, 28), (14, 25), (14, 20), (8, 25)], 1);
      })
      // The petals are a star, and the moon grows in the middle.
      ..form(Tones.ghost, (m) {
        m
          ..poly([(8, 0), (11, 8), (8, 16), (5, 8)], 1)
          ..poly([(0, 8), (8, 5), (16, 8), (8, 11)], 1)
          ..poly([(3, 2), (11, 5), (13, 14), (5, 11)], 1)
          ..poly([(13, 2), (11, 11), (3, 14), (5, 5)], 1);
      })
      ..oval(5, 5, 6, 6, Ink.gold[4])
      ..oval(7 + frame, 5, 4, 4, Ink.purple[1])
      ..shape([(2, 37), (14, 37), (12, 47), (4, 47)], Tones.purple)
      ..rect(2, 37, 12, 2, Ink.purple[3])
      ..dots([(6, 42), (9, 44)], Ink.gold[4]);
  }, frames: 2),
  'toadstool_lamp': Piece(1, 2, (a, frame) {
    final glow = frame == 0 ? Ink.mint[2] : Ink.mint[3];
    a
      ..box(6, 14, 4, 16, Tones.bone)
      ..box(10, 23, 3, 7, Tones.bone)
      ..form(Tones.mint, (m) {
        m
          ..oval(0, 3, 16, 20, 1)
          ..rect(0, 13, 16, 12, 0);
      })
      ..ball(9, 19, 7, 5, Tones.mint)
      ..rect(2, 13, 12, 1, glow)
      ..rect(4, 7, 2, 2, Ink.gray[6])
      ..rect(9, 5, 2, 2, Ink.gray[6])
      ..rect(11, 9, 2, 2, Ink.gray[6])
      ..dots([(3, 17 + frame), (13, 16 - frame)], glow);
  }, frames: 2),
};

final Map<String, Piece> packWallPieces = {
  // Midnight Library.
  'floating_books': Piece(3, 1, (a, frame) {
    for (final (i, (x, tone)) in [
      (1, Tones.wine),
      (17, Tones.leaf),
      (33, Tones.purple),
    ].indexed) {
      // They flap like birds, but slower.
      final up = (i + frame).isEven;
      final wing = up ? 2 : 5;
      a
        ..shape([
          (x, wing),
          (x + 7, 8),
          (x + 14, wing),
          (x + 14, wing + 4),
          (x + 7, 13),
          (x, wing + 4),
        ], tone)
        ..poly([
          (x + 1, wing - 1),
          (x + 7, 7),
          (x + 7, 10),
          (x + 1, wing + 2),
        ], Ink.gray[6])
        ..poly([
          (x + 13, wing - 1),
          (x + 7, 7),
          (x + 7, 10),
          (x + 13, wing + 2),
        ], Ink.gray[5]);
    }
  }, frames: 2),
  'star_map': Piece(3, 2, (a, frame) {
    a
      ..box(2, 4, 44, 24, Tones.navy)
      ..rect(4, 6, 40, 20, Ink.blue[0])
      ..box(1, 2, 46, 3, Tones.lightWood)
      ..box(1, 27, 46, 3, Tones.lightWood)
      // The stars show a sleeping cat.
      ..path([
        (10, 20),
        (12, 12),
        (15, 15),
        (19, 11),
        (21, 17),
        (30, 14),
        (36, 19),
        (28, 22),
        (10, 20),
      ], Ink.blue[2]);
    for (final (i, (x, y)) in [
      (10, 20),
      (12, 12),
      (19, 11),
      (21, 17),
      (30, 14),
      (36, 19),
      (28, 22),
    ].indexed) {
      a.rect(x - 1, y - 1, 2, 2, Ink.gold[(i + frame).isEven ? 4 : 3]);
    }
    a
      ..dots([(7, 9), (26, 8), (34, 9), (41, 13), (17, 23)], Ink.blue[4])
      ..ball(37, 7, 5, 5, Tones.gold);
  }, frames: 2),
  // Phantom Carnival.
  'carnival_bunting': Piece(3, 1, (a, _) {
    a.path([(0, 2), (12, 5), (24, 6), (36, 5), (47, 2)], Ink.gray[5]);
    for (final (i, (x, y)) in [
      (2, 4),
      (11, 6),
      (20, 7),
      (29, 6),
      (38, 4),
    ].indexed) {
      final tone = [Tones.red, Tones.gold, Tones.purple, Tones.mint][i % 4];
      a.shape([(x, y), (x + 8, y), (x + 4, y + 8)], tone);
    }
  }),
  'funny_mirror': Piece(2, 3, (a, frame) {
    a
      ..form(Tones.red, (m) {
        m
          ..oval(3, 2, 26, 22, 1)
          ..oval(3, 23, 26, 23, 1)
          ..rect(7, 14, 18, 20, 1);
      }, shade: 2)
      ..oval(6, 5, 20, 17, Ink.blue[4])
      ..oval(6, 26, 20, 17, Ink.blue[4])
      ..rect(10, 14, 12, 20, Ink.blue[4])
      ..line(10, 15, 17, 8, Ink.blue[5], thick: 2);
    // Whoever looks in has a very long neck.
    final x = 12 + frame;
    a
      ..form(Tones.ghost, (m) {
        m
          ..oval(x, 11, 9, 9, 1)
          ..rect(x + 3, 18, 3, 13, 1)
          ..oval(x - 3, 29, 15, 12, 1);
      })
      ..rect(x + 2, 14, 2, 2, Ink.outline)
      ..rect(x + 6, 14, 2, 2, Ink.outline);
    for (final (bulbX, bulbY) in [
      (15, 2),
      (5, 8),
      (26, 8),
      (7, 22),
      (24, 22),
      (5, 37),
      (26, 37),
      (15, 44), //
    ]) {
      a.rect(bulbX, bulbY, 2, 2, Ink.gold[4]);
    }
  }, frames: 2),
  // Moonlit Greenhouse.
  'firefly_jars': Piece(3, 1, (a, frame) {
    a.path([(0, 1), (24, 3), (47, 1)], Ink.wood[4]);
    for (final (i, x) in [5, 20, 35].indexed) {
      final shift = (i + frame) % 2;
      a
        ..rect(x + 3, 2, 1, 3, Ink.gray[4])
        ..rect(x + 1, 4, 6, 2, Ink.gold[2])
        ..box(x, 6, 8, 9, Tones.sky)
        ..rect(x + 1, 7, 6, 7, Ink.blue[1])
        ..rect(x + 2 + shift, 8 + shift, 2, 2, Ink.gold[4])
        ..rect(x + 5 - shift, 11 - shift, 1, 1, Ink.leaf[5])
        ..px(x + 3 - shift, 12, Ink.gold[3]);
    }
  }, frames: 2),
  'moth_frame': Piece(2, 2, (a, frame) {
    // It only sits there because it likes the frame.
    final spread = frame * 2;
    a
      ..box(2, 2, 28, 28, Tones.wood, shade: 2)
      ..rect(5, 5, 22, 22, Ink.gold[5])
      ..form(Tones.mint, (m) {
        m
          ..poly([(15, 14), (7 + spread, 7), (6 + spread, 15), (15, 19)], 1)
          ..poly([(17, 14), (25 - spread, 7), (26 - spread, 15), (17, 19)], 1)
          ..poly([(15, 17), (9 + spread, 18), (10 + spread, 25)], 1)
          ..poly([(17, 17), (23 - spread, 18), (22 - spread, 25)], 1);
      })
      ..rect(9 + spread, 11, 2, 2, Ink.purple[2])
      ..rect(21 - spread, 11, 2, 2, Ink.purple[2])
      ..box(15, 11, 2, 11, Tones.night)
      ..dots([(14, 9), (13, 8), (17, 9), (18, 8)], Ink.night[4]);
  }, frames: 2),
};
