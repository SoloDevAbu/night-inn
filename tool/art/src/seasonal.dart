import 'art.dart';
import 'colors.dart';
import 'furniture.dart';

void _star(Art a, int x, int y, Tone tone) => a.form(tone, (m) {
  m
    ..poly([(x + 5, y), (x + 8, y + 10), (x + 3, y + 10)], 1)
    ..poly([(x, y + 4), (x + 11, y + 4), (x + 6, y + 8), (x + 5, y + 8)], 1)
    ..poly([
      (x + 3, y + 6),
      (x + 8, y + 6),
      (x + 10, y + 11),
      (x + 6, y + 9),
      (x + 5, y + 9),
      (x + 1, y + 11),
    ], 1);
});

/// Decorations that are sold during a seasonal event, sorted into events by
/// assets/content/events/decorations.json.
final Map<String, Piece> seasonalFloorPieces = {
  // Secret Admirers.
  'heart_pouffe': Piece(1, 1, (a, _) {
    a
      ..form(Tones.red, (m) {
        m
          ..oval(1, 2, 8, 9, 1)
          ..oval(7, 2, 8, 9, 1)
          ..poly([(1, 7), (15, 7), (10, 14), (6, 14)], 1);
      }, shade: 2)
      ..rect(4, 4, 2, 2, Ink.red[3])
      ..px(8, 8, Ink.gold[3])
      ..rect(4, 13, 2, 2, Ink.wood[3])
      ..rect(10, 13, 2, 2, Ink.wood[3]);
  }),
  'rose_arch': Piece(3, 4, (a, _) {
    a
      ..form(Tones.cloth, (m) {
        m
          ..oval(4, 3, 40, 40, 1)
          ..rect(4, 23, 40, 40, 1)
          ..oval(9, 8, 30, 32, 0)
          ..rect(9, 24, 30, 40, 0);
      })
      ..clear(9, 40, 30, 24);
    for (final (i, (x, y)) in [
      (2, 54), (5, 47), (2, 40), (5, 33), (1, 26), (4, 18), (8, 10), (14, 4),
      (21, 1), (28, 4), (34, 9), (38, 17), (41, 25), (37, 33), (41, 41),
      (38, 48), (41, 55), //
    ].indexed) {
      a.ball(x - 1, y + 1, 8, 6, Tones.leaf);
      if (i.isEven) {
        a
          ..ball(x, y, 6, 6, i % 4 == 0 ? Tones.red : Tones.pink)
          ..px(x + 2, y + 2, i % 4 == 0 ? Ink.red[0] : Ink.rose[3]);
      }
    }
  }),
  // Blossom Moon.
  'odd_egg_basket': Piece(2, 1, (a, frame) {
    a
      ..ball(5, 4, 8, 9, Tones.sky)
      ..rect(6, 7, 6, 1, Ink.rose[4])
      ..ball(12, 2 - frame, 8, 11, Tones.mint)
      ..dots([(14, 5 - frame), (17, 7 - frame)], Ink.gold[4])
      ..ball(19, 4, 8, 9, Tones.pink)
      // This one looks back.
      ..rect(21, 6, 2, 2, Ink.outline)
      ..rect(24, 6, 2, 2, Ink.outline)
      ..shape([(3, 9), (29, 9), (26, 15), (6, 15)], Tones.lightWood);
    for (var x = 6; x < 27; x += 4) {
      a.rect(x, 11, 2, 2, Ink.wood[2]);
    }
  }, frames: 2),
  'blossom_tree': Piece(3, 4, (a, frame) {
    a
      ..form(Tones.wood, (m) {
        m
          ..path([(24, 52), (23, 40), (27, 30), (24, 20)], 1, thick: 4)
          ..path([(24, 38), (14, 28)], 1, thick: 3)
          ..path([(27, 34), (36, 26)], 1, thick: 3);
      })
      ..form(Tones.pink, (m) {
        m
          ..oval(2, 15, 22, 16, 1)
          ..oval(25, 13, 21, 17, 1)
          ..oval(9, 2, 29, 22, 1);
      }, shade: 2);
    for (var i = 0; i < 26; i++) {
      final x = 5 + i * i * 7 % 39;
      final y = 5 + i * 13 % 23;
      if (a.get(x, y) == Tones.pink.mid) {
        a.rect(x, y, 2, 1, Ink.rose[i.isEven ? 6 : 4]);
      }
    }
    a
      ..rect(8, 36 + frame * 3, 2, 1, Ink.rose[5])
      ..rect(38, 41 - frame * 3, 2, 1, Ink.rose[5])
      ..rect(17, 45 + frame, 2, 1, Ink.rose[6])
      ..box(13, 51, 24, 12, Tones.navy, shade: 2)
      ..rect(12, 51, 26, 2, Ink.blue[3])
      ..rect(17, 57, 16, 1, Ink.blue[4]);
  }, frames: 2),
  // Firefly Nights.
  'moonbathing_chair': Piece(3, 2, (a, _) {
    a
      ..line(15, 20, 9, 30, Ink.wood[4], thick: 2)
      ..line(18, 22, 24, 30, Ink.wood[4], thick: 2)
      ..line(37, 22, 41, 30, Ink.wood[4], thick: 2)
      ..form(
        Tones.cloth,
        (m) => m.path([(4, 4), (16, 19), (42, 19)], 1, thick: 4),
      );
    // Stripes.
    for (var i = 0; i < 4; i++) {
      a.rect(20 + i * 6, 19, 3, 4, Ink.blue[3]);
    }
    a
      ..line(7, 7, 9, 10, Ink.blue[3], thick: 3)
      ..line(12, 14, 13, 16, Ink.blue[3], thick: 3)
      // Moon cream.
      ..box(33, 11, 5, 8, Tones.gold)
      ..rect(34, 9, 3, 2, Ink.gray[6])
      ..oval(34, 13, 3, 3, Ink.night[7]);
  }),
  'ice_lolly_cart': Piece(2, 3, (a, frame) {
    a
      ..rect(15, 12, 2, 18, Ink.gray[5])
      ..form(Tones.cloth, (m) {
        m
          ..oval(2, 2, 28, 22, 1)
          ..rect(0, 13, 32, 14, 0);
      })
      ..poly([(8, 13), (12, 3), (15, 3), (14, 13)], Ink.mint[2])
      ..poly([(19, 13), (18, 3), (21, 4), (25, 13)], Ink.mint[2])
      ..box(3, 27, 26, 14, Tones.sky, shade: 2)
      ..rect(2, 26, 28, 2, Ink.gray[6])
      // A lolly on the front, and its cold breath.
      ..box(13, 30, 5, 7, Tones.rose)
      ..rect(15, 37, 1, 3, Ink.wood[5])
      ..dots([(7, 24 - frame), (9, 22 + frame), (24, 23 - frame)], Ink.blue[5])
      ..ball(4, 37, 10, 10, Tones.wood)
      ..ball(18, 37, 10, 10, Tones.wood)
      ..rect(8, 41, 2, 2, Ink.gold[3])
      ..rect(22, 41, 2, 2, Ink.gold[3]);
  }, frames: 2),
  // Falling Star Week.
  'star_that_missed': Piece(1, 1, (a, frame) {
    final glow = frame == 0 ? Ink.gold[4] : Ink.gold[5];
    a
      ..ball(0, 11, 16, 5, Tones.wood)
      ..form(Tones.gold, (m) {
        m
          ..poly([(9, 1), (12, 7), (8, 13), (5, 6)], 1)
          ..poly([(1, 4), (15, 6), (11, 11), (4, 9)], 1)
          ..rect(4, 7, 8, 6, 1);
      })
      ..rect(6, 7, 1, 2, Ink.outline)
      ..rect(9, 7, 1, 2, Ink.outline)
      ..dots([(2, 9 - frame), (14, 2 + frame)], glow);
  }, frames: 2),
  'brass_telescope': Piece(2, 3, (a, frame) {
    a
      ..line(15, 24, 6, 46, Ink.wood[4], thick: 2)
      ..line(16, 24, 25, 46, Ink.wood[4], thick: 2)
      ..line(15, 24, 15, 46, Ink.wood[3], thick: 2)
      ..form(Tones.brass, (m) {
        m
          ..line(4, 25, 15, 17, 1, thick: 4)
          ..line(13, 16, 22, 9, 1, thick: 6)
          ..line(22, 7, 24, 5, 1, thick: 7);
      })
      ..line(12, 18, 14, 22, Ink.gold[4])
      ..line(27, 4, 30, 9, Ink.blue[4], thick: 2)
      ..ball(12, 22, 7, 6, Tones.iron)
      ..px(29, 6 + frame, Ink.gray[6]);
  }, frames: 2),
  // Pumpkin Parade.
  'candy_cauldron': Piece(2, 2, (a, frame) {
    a
      ..ball(5, 6, 6, 6, Tones.red)
      ..ball(10, 4, 7, 7, Tones.orange)
      ..ball(16, 5, 6, 6, Tones.mint)
      ..ball(21, 7, 6, 5, Tones.purple)
      ..poly([(3, 4), (6, 7), (3, 9)], Ink.red[3])
      ..rect(12, 6, 3, 1, Ink.gold[4])
      ..form(Tones.black, (m) {
        m
          ..oval(3, 9, 26, 20, 1)
          ..rect(2, 10, 28, 4, 1);
      }, shade: 2)
      ..rect(6, 27, 3, 4, Ink.night[2])
      ..rect(23, 27, 3, 4, Ink.night[2]);
    // Whoever lives below the sweets is only counting them.
    if (frame == 0) {
      a
        ..rect(10, 18, 3, 3, Ink.gold[4])
        ..rect(19, 18, 3, 3, Ink.gold[4])
        ..rect(11, 19, 1, 2, Ink.outline)
        ..rect(20, 19, 1, 2, Ink.outline);
    } else {
      a
        ..rect(10, 20, 3, 1, Ink.gold[3])
        ..rect(19, 20, 3, 1, Ink.gold[3]);
    }
  }, frames: 2),
  'pumpkin_tower': Piece(2, 3, (a, frame) {
    for (final (i, (x, y, w, h)) in [
      (3, 30, 26, 17),
      (6, 16, 20, 15),
      (9, 5, 14, 12), //
    ].indexed) {
      a.form(i == 1 ? Tones.bone : Tones.orange, (m) {
        m
          ..oval(x, y, w * 3 ~/ 5, h, 1)
          ..oval(x + w * 2 ~/ 5, y, w * 3 ~/ 5, h, 1)
          ..oval(x + w ~/ 4, y - 1, w ~/ 2, h + 1, 1);
      }, shade: 2);
    }
    final light = frame == 0 ? Ink.gold[4] : Ink.gold[3];
    a
      ..rect(15, 1, 3, 4, Ink.leaf[3])
      ..poly([(8, 38), (11, 33), (14, 38)], light)
      ..poly([(18, 38), (21, 33), (24, 38)], light)
      ..rect(9, 41, 14, 2, light)
      ..rect(12, 41, 2, 1, Ink.orange[1])
      ..rect(18, 42, 2, 1, Ink.orange[1])
      ..rect(11, 21, 2, 3, Ink.outline)
      ..rect(19, 21, 2, 3, Ink.outline)
      ..rect(14, 26, 4, 2, Ink.outline)
      ..rect(13, 9, 2, 1, light)
      ..rect(18, 9, 2, 1, light)
      ..rect(14, 12, 5, 1, light);
  }, frames: 2),
  // Long Night Fair.
  'snow_guest': Piece(1, 2, (a, _) {
    a
      ..form(Tones.cloth, (m) {
        m
          ..oval(0, 14, 16, 17, 1)
          ..rect(1, 23, 14, 8, 1)
          ..oval(2, 4, 12, 13, 1);
      }, shade: 2)
      ..rect(5, 9, 2, 2, Ink.outline)
      ..rect(9, 9, 2, 2, Ink.outline)
      ..rect(7, 11, 4, 1, Ink.orange[2])
      ..rect(3, 15, 10, 2, Ink.red[2])
      ..rect(10, 16, 2, 5, Ink.red[2])
      ..rect(7, 20, 2, 2, Ink.outline)
      ..rect(7, 24, 2, 2, Ink.outline)
      ..box(4, 1, 8, 4, Tones.black)
      ..rect(2, 5, 12, 1, Ink.night[4]);
  }),
  'bauble_pine': Piece(3, 4, (a, frame) {
    a
      ..box(20, 52, 8, 5, Tones.darkWood)
      ..box(14, 55, 20, 8, Tones.red, shade: 2)
      ..form(Tones.leaf, (m) {
        m
          ..poly([(24, 5), (35, 23), (13, 23)], 1)
          ..poly([(24, 14), (40, 38), (8, 38)], 1)
          ..poly([(24, 26), (46, 53), (2, 53)], 1);
      }, shade: 2)
      ..path([(16, 20), (24, 23), (33, 19)], Ink.gold[3])
      ..path([(12, 34), (24, 38), (37, 32)], Ink.gold[3])
      ..path([(6, 49), (24, 52), (42, 47)], Ink.gold[3]);
    for (final (i, (x, y)) in [
      (18, 25), (28, 26), (13, 38), (23, 41), (33, 37), (9, 47), (19, 46),
      (29, 45), (38, 49), (23, 14), //
    ].indexed) {
      final lit = (i + frame).isEven;
      a.ball(
        x,
        y,
        4,
        4,
        [Tones.red, Tones.gold, Tones.sky, Tones.purple][i % 4],
      );
      if (lit) a.px(x + 1, y + 1, Ink.gray[6]);
    }
    _star(a, 18, 0, Tones.gold);
  }, frames: 2),
};

final Map<String, Piece> seasonalWallPieces = {
  'love_letter_line': Piece(3, 1, (a, _) {
    a.path([(0, 2), (24, 4), (47, 2)], Ink.wood[4]);
    for (final (i, x) in [3, 18, 33].indexed) {
      a
        ..box(x, 5, 12, 9, i == 1 ? Tones.pink : Tones.bone)
        ..line(x + 1, 6, x + 5, 9, Ink.rose[3])
        ..line(x + 10, 6, x + 6, 9, Ink.rose[3])
        ..rect(x + 5, 9, 2, 2, Ink.red[2])
        ..rect(x + 5, 2, 2, 4, Ink.wood[5]);
    }
  }),
  'lost_kite': Piece(2, 3, (a, frame) {
    a
      ..shape([(16, 1), (29, 13), (16, 29), (3, 13)], Tones.sky, shade: 2)
      ..poly([(16, 3), (26, 13), (16, 13)], Ink.rose[5])
      ..poly([(16, 13), (16, 26), (6, 13)], Ink.gold[4])
      ..line(16, 2, 16, 28, Ink.wood[3])
      ..line(4, 13, 28, 13, Ink.wood[3])
      ..path([
        (16, 29),
        (13 + frame * 2, 34),
        (18, 39),
        (14 + frame * 2, 45),
      ], Ink.gray[5])
      ..box(10 + frame * 2, 33, 6, 3, Tones.red)
      ..box(15, 38, 6, 3, Tones.mint)
      // It does not look lost at all.
      ..rect(12, 10, 1, 2, Ink.outline)
      ..rect(19, 10, 1, 2, Ink.outline)
      ..path([(13, 16), (16, 18), (19, 16)], Ink.outline);
  }, frames: 2),
  'paper_lanterns': Piece(3, 1, (a, frame) {
    a.path([(0, 1), (24, 2), (47, 1)], Ink.wood[4]);
    for (final (i, (x, tone)) in [
      (2, Tones.orange),
      (18, Tones.mint),
      (34, Tones.rose), //
    ].indexed) {
      a
        ..rect(x + 5, 1, 1, 3, Ink.gray[4])
        ..ball(x, 3, 12, 11, tone)
        ..oval(x + 3, 5, 6, 7, (i + frame).isEven ? Ink.gold[4] : Ink.gold[5])
        ..rect(x + 1, 8, 10, 1, tone.dark)
        ..rect(x + 4, 2, 4, 1, Ink.wood[2])
        ..rect(x + 4, 14, 4, 1, Ink.wood[2]);
    }
  }, frames: 2),
  'jars_of_wishes': Piece(3, 1, (a, frame) {
    a.box(1, 13, 46, 2, Tones.lightWood);
    for (final (i, x) in [3, 14, 25, 36].indexed) {
      a
        ..rect(x + 1, 2, 7, 2, Ink.wood[4])
        ..box(x, 4, 9, 9, Tones.navy)
        ..rect(x + 1, 5, 7, 7, Ink.blue[0]);
      final up = (i + frame).isEven ? 0 : 2;
      a
        ..rect(x + 3, 6 + up, 3, 1, Ink.gold[4])
        ..rect(x + 4, 5 + up, 1, 3, Ink.gold[4])
        ..px(x + 6, 10 - up, Ink.gray[6])
        ..px(x + 2, 9, Ink.blue[4]);
    }
  }, frames: 2),
  'hovering_hats': Piece(3, 1, (a, frame) {
    for (final (i, (x, tone, band)) in [
      (1, Tones.grape, Ink.gold[3]),
      (17, Tones.black, Ink.red[2]),
      (33, Tones.darkLeaf, Ink.orange[2]), //
    ].indexed) {
      final y = (i + frame).isEven ? 1 : 2;
      a
        ..form(tone, (m) {
          m
            ..oval(x, y + 8, 14, 5, 1)
            ..poly([
              (x + 3, y + 10),
              (x + 7, y),
              (x + 9, y),
              (x + 11, y + 10),
            ], 1);
        })
        ..rect(x + 4, y + 8, 7, 1, band);
    }
  }, frames: 2),
  'star_lanterns': Piece(3, 1, (a, frame) {
    a.path([(0, 1), (24, 3), (47, 1)], Ink.leaf[2], thick: 2);
    for (final (i, x) in [3, 18, 33].indexed) {
      a.rect(x + 5, 2, 1, 3, Ink.gray[4]);
      _star(a, x, 3, i == 1 ? Tones.red : Tones.gold);
      a.rect(x + 5, 8, 2, 2, (i + frame).isEven ? Ink.gold[5] : Ink.gold[4]);
    }
  }, frames: 2),
};
