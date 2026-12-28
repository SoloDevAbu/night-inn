import '../colors.dart';
import 'doll.dart';

final Map<String, DrawDoll> uncommonGuests = {
  'madame_whisp': (d) {
    ghostBody(d, tone(Ink.purple, 3 - 1), top: 4);
    d.body
      ..form(Tones.grape, (m) {
        m
          ..oval(3, 3, 18, 15, 1)
          ..rect(3, 10, 3, 14, 1)
          ..rect(18, 10, 3, 14, 1)
          ..oval(6, 7, 12, 11, 0);
      })
      ..oval(7, 7, 10, 10, Ink.night[9])
      ..dots([(5, 6), (8, 4), (12, 3), (16, 4), (19, 7)], Ink.gold[3])
      ..ball(7, 18, 10, 9, (
        light: Ink.gray[6],
        mid: d.sway == 0 ? Ink.mint[3] : Ink.mint[2],
        dark: Ink.mint[2],
      ))
      ..rect(9, 20, 2, 2, Ink.gray[6])
      ..rect(8, 27, 8, 2, Ink.gold[2])
      ..rect(5, 21, 2, 3, Ink.night[9])
      ..rect(17, 21, 2, 3, Ink.night[9]);
    d.eyes(10, 14, 10);
    d.body.rect(7, 14, 10, 2, Ink.purple[1]);
  },
  'professor_yawn': (d) {
    d.legs(8, 13, 27, Tones.lime, Tones.wood);
    gown(d, 15, 28, Tones.black, flare: 3);
    d.body
      ..poly([(10, 15), (14, 15), (12, 21)], Ink.gray[6])
      ..form(Tones.lime, (m) {
        m
          ..oval(5, 5, 14, 12, 1)
          ..poly([(6, 9), (1, 6), (5, 14)], 1)
          ..poly([(18, 9), (23, 6), (18, 14)], 1);
      })
      ..box(5, 4, 14, 2, Tones.black)
      ..rect(8, 2, 8, 2, Ink.night[3])
      ..rect(18, 5, 1, 4 + d.sway, Ink.gold[3])
      ..ball(5, 7, 7, 7, Tones.cloth)
      ..ball(12, 7, 7, 7, Tones.cloth)
      ..oval(10, 14, 4, 3, Ink.red[0]);
    d.eyes(8, 15, 9);
  },
  'tilda_tock': (d) {
    d.legs(8, 13, 28, Tones.wood, Tones.black);
    d.body
      ..box(6, 11, 12, 18, Tones.wood, shade: 2)
      ..form(Tones.lightWood, (m) {
        m
          ..oval(4, 2, 16, 14, 1)
          ..rect(4, 9, 16, 5, 1);
      })
      ..oval(6, 4, 12, 10, Ink.gold[5])
      ..rect(12, 5, 1, 3, Ink.outline)
      ..rect(8, 16, 8, 6, Ink.wood[0])
      ..rect(12, 16, 1, 3, Ink.gold[2])
      ..rect(10 + d.sway * 2, 19, 3, 2, Ink.gold[3])
      ..box(6, 22, 12, 7, Tones.cloth)
      ..rect(8, 25, 3, 2, Ink.rose[4]);
    d
      ..eyes(9, 14, 8)
      ..blush(8, 14, 11);
  },
  'captain_driftwood': (d) {
    ghostBody(d, Tones.mint, top: 6, x: 3);
    d.body
      ..form(Tones.black, (m) {
        m
          ..oval(1, 5, 20, 7, 1)
          ..oval(5, 1, 12, 9, 1);
      })
      ..rect(2, 9, 18, 1, Ink.gold[2])
      ..rect(10, 4, 3, 2, Ink.gray[6])
      ..dots([(4, 7), (5, 6), (17, 7), (15, 3)], Ink.rose[5])
      ..rect(12, 12, 5, 4, Ink.night[1])
      ..line(4, 11, 13, 12, Ink.night[1])
      ..path([(6, 19), (10, 22), (14, 19)], Ink.mint[1])
      // The anchor.
      ..rect(19, 16, 2, 12, Ink.gray[4])
      ..rect(17, 18, 6, 1, Ink.gray[4])
      ..rect(19, 14, 2, 2, Ink.gray[5])
      ..path([(16, 24), (17, 27), (20, 28), (22, 26), (22, 24)], Ink.gray[4]);
    d.eyes(8, 8, 13);
  },
  'lumpkin': (d) {
    d.legs(5, 14, 26, Tones.cloth, Tones.cloth, width: 5);
    d.body
      ..form(Tones.sky, (m) {
        m
          ..oval(2, 18, 20, 11, 1)
          ..rect(3, 20, 18, 7, 1);
      }, shade: 2)
      ..form(Tones.pink, (m) {
        m
          ..oval(1, 11, 22, 10, 1)
          ..rect(2, 13, 20, 6, 1);
      }, shade: 2)
      ..form(Tones.cloth, (m) {
        m
          ..oval(4, 3, 16, 10, 1)
          ..rect(5, 4, 14, 8, 1);
      }, shade: 2)
      ..rect(5, 22, 1, 4, Ink.gray[6])
      ..rect(9, 22, 1, 5, Ink.gray[6])
      ..rect(14, 22, 1, 5, Ink.gray[6])
      ..rect(18, 22, 1, 4, Ink.gray[6])
      ..dots([(5, 16), (10, 17), (15, 16), (19, 15)], Ink.gray[6]);
    d
      ..bigEyes(8, 14, 6)
      ..blush(6, 16, 10);
  },
  'mr_lastpost': (d) {
    d.legs(8, 13, 24, Tones.navy, Tones.black);
    d.body
      ..box(7, 11, 10, 14, Tones.navy, shade: 2)
      ..form(Tones.navy, (m) => m.rect(8, 9, 8, 3, 1))
      ..rect(10, 9, 4, 1, Ink.outline)
      ..dots([(12, 14), (12, 17), (12, 20)], Ink.gold[3])
      // The hat hovers where a head would be.
      ..box(7, 3 - d.sway, 11, 3, Tones.navy)
      ..rect(7, 6 - d.sway, 13, 1, Ink.outline)
      ..rect(11, 4 - d.sway, 3, 1, Ink.gold[3]);
    arms(d, 4, 17, 12, Tones.navy, Tones.cloth);
    d.body
      ..line(8, 11, 16, 20, Ink.wood[3], thick: 2)
      ..box(13, 19, 9, 8, Tones.wood)
      ..rect(13, 21, 9, 1, Ink.wood[2])
      ..box(14, 16, 4, 4, Tones.cloth)
      ..box(18, 15, 4, 5, Tones.bone)
      ..rect(19, 17, 1, 1, Ink.red[2]);
  },
  'the_odd_socks': (d) {
    for (final (i, (x, y, sock)) in [
      (1, 10, Tones.red),
      (9, 5, Tones.leaf),
      (16, 11, Tones.gold),
    ].indexed) {
      final top = y + (d.asleep ? 0 : (d.frame + i) % 2);
      d.body
        ..form(sock, (m) {
          m
            ..oval(x, top, 7, 9, 1)
            ..rect(x + 1, top + 5, 5, 26 - top, 1);
        })
        ..rect(x + 2, top + 5, 5, 1, Ink.outline)
        ..rect(x + 1, 27, 5, 1, Ink.gray[6]);
      if (d.asleep) {
        d.body.rect(x + 1, top + 3, 5, 1, Ink.outline);
      } else {
        d.body
          ..rect(x + 1, top + 1, 2, 3, Ink.gray[6])
          ..rect(x + 4, top + 1, 2, 3, Ink.gray[6])
          ..px(x + 2, top + 2, Ink.outline)
          ..px(x + 5, top + 2, Ink.outline);
      }
    }
    d.body
      ..rect(1, 22, 22, 2, Ink.wood[4])
      ..rect(11, 21, 3, 4, Ink.wood[5]);
  },
  'lady_umbrage': (d) {
    d.legs(9, 13, 25, Tones.night, Tones.wine, width: 2, shoeHeight: 4);
    d.body
      ..rect(11, 1, 2, 4, Ink.gray[4])
      ..form(Tones.black, (m) {
        m
          ..oval(1, 4, 22, 20, 1)
          ..rect(0, 15, 24, 12, 0)
          ..poly([(6, 14), (18, 14), (15, 26), (9, 26)], 1);
      }, shade: 2)
      ..path([(12, 4), (7, 8), (6, 14)], Ink.night[4])
      ..path([(12, 4), (17, 8), (18, 14)], Ink.night[4])
      ..rect(8, 13, 8, 7, Ink.night[8])
      ..rect(8, 19, 8, 1, Ink.night[7])
      ..line(8, 13, 11, 14, Ink.outline)
      ..line(15, 13, 13, 14, Ink.outline)
      ..rect(11, 18, 3, 1, Ink.rose[2]);
    d.eyes(10, 14, 15);
  },
  'fitz_static': (d) {
    d.legs(7, 14, 25, Tones.wood, Tones.black, width: 2);
    d.body
      ..path([(11, 9), (6, 2)], Ink.gray[4])
      ..path([(12, 9), (16, 6), (15, 2)], Ink.gray[4])
      ..rect(5, 1, 2, 2, Ink.red[2])
      ..rect(14, 1, 2, 2, Ink.red[2])
      ..box(2, 9, 20, 17, Tones.wood, shade: 2)
      ..form(tone(Ink.gray, 4), (m) {
        m
          ..oval(4, 11, 13, 12, 1)
          ..rect(5, 12, 11, 10, 1);
      })
      ..rect(18, 12, 2, 2, Ink.gold[3])
      ..rect(18, 16, 2, 2, Ink.gold[3])
      ..rect(18, 20, 2, 3, Ink.wood[1]);
    for (var y = 12 + d.beat; y < 22; y += 2) {
      d.body.rect(6 + (y * 3 + d.frame) % 4, y, 4, 1, Ink.gray[5]);
    }
    d
      ..bigEyes(7, 12, 14)
      ..body.rect(9, 19, 4, 1, Ink.outline);
  },
  'cornelius_cobb': (d) {
    d.legs(8, 12, 25, Tones.navy, Tones.gold);
    d.body
      ..box(6, 15, 11, 11, Tones.orange, shade: 2)
      ..box(1, 16, 6, 3, Tones.orange)
      ..box(16, 16, 6, 3, Tones.orange)
      ..rect(1, 19, 2, 2, Ink.gold[3])
      ..rect(20, 19, 2, 2, Ink.gold[3])
      ..rect(8, 20, 3, 3, Ink.blue[3])
      ..rect(12, 16, 1, 9, Ink.orange[1])
      ..ball(6, 6, 11, 10, tone(Ink.gold, 4))
      ..box(2, 6, 17, 2, Tones.wood)
      ..shape([(6, 6), (8, 1), (13, 1), (15, 6)], Tones.wood)
      ..rect(7, 14, 9, 2, Ink.gold[2])
      ..rect(11, 11, 2, 2, Ink.orange[2]);
    d.eyes(9, 14, 9);
    d.body
      ..path([(9, 13), (11, 14), (14, 13)], Ink.wood[1])
      // The crow.
      ..shape([(15, 15), (17, 10), (21, 10), (21, 15)], Tones.black)
      ..ball(17, 7, 5, 5, Tones.black)
      ..rect(21, 9 + d.sway, 2, 1, Ink.gold[3])
      ..px(19, 8, Ink.gray[6]);
  },
  'chef_clatter': (d) {
    d
      ..floats = true
      ..body.form(Tones.cloth, (m) {
        m
          ..oval(3, 3, 9, 10, 1)
          ..oval(11, 3, 9, 10, 1)
          ..oval(7, 2, 9, 10, 1)
          ..rect(6, 9, 11, 7, 1);
      }, shade: 2)
      ..body.rect(6, 14, 11, 1, Ink.gray[4])
      ..body.form(Tones.wood, (m) {
        m
          ..oval(3, 20, 9, 5, 1)
          ..oval(11, 20, 9, 5, 1)
          ..rect(2, 19, 2, 2, 1)
          ..rect(19, 19, 2, 2, 1);
      });
    // The ladle swings by itself.
    d.body
      ..line(20, 13 - d.sway, 20, 23 - d.sway, Ink.gray[4])
      ..ball(17, 24 - d.sway, 6, 5, Tones.stone);
  },
  'brie_the_pale': (d) {
    d
      ..floats = true
      ..body.form(tone(Ink.gold, 4), (m) {
        m.poly([(3, 14), (21, 9), (21, 27), (3, 27)], 1);
      }, shade: 2)
      ..body.poly([(3, 14), (21, 9), (21, 12), (3, 17)], Ink.gray[6])
      ..body.oval(15, 21, 4, 4, Ink.gold[2])
      ..body.oval(5, 23, 3, 3, Ink.gold[2])
      ..body.oval(17, 14, 3, 3, Ink.gold[2])
      ..body.form(Tones.cloth, (m) {
        m
          ..poly([(5, 13), (13, 4), (22, 10), (23, 25), (19, 27), (19, 12)], 1)
          ..poly([(5, 13), (2, 24), (4, 25), (7, 14)], 1);
      })
      ..body.dots([(11, 6), (14, 6), (17, 8)], Ink.rose[4])
      ..bigEyes(8, 13, 17)
      ..blush(6, 15, 21);
  },
  'thistlewick': (d) {
    d.legs(9, 14, 28, Tones.skin, Tones.wood);
    d.body
      ..form(Tones.darkWood, (m) {
        m.oval(1, 11, 17, 18, 1);
        for (final (x, y) in [(1, 11), (0, 16), (0, 21), (2, 26), (5, 8)]) {
          m.poly([(x, y), (x + 7, y + 1), (x + 5, y + 5)], 1);
        }
      }, shade: 2)
      ..dots([(4, 16), (3, 20), (5, 24), (7, 14), (7, 20)], Ink.wood[5])
      ..form(Tones.lightWood, (m) {
        m
          ..oval(8, 12, 11, 9, 1)
          ..oval(9, 19, 9, 10, 1);
      })
      ..rect(18, 16, 2, 2, Ink.outline)
      ..shape([(6, 13), (10, 5), (7, 2), (13, 1), (18, 13)], Tones.navy)
      ..rect(7, 11, 11, 2, Ink.gold[3])
      ..dots([(11, 6), (13, 9)], Ink.gold[4])
      ..path([(21, 30), (21, 20), (20, 14), (22, 10)], Ink.wood[4])
      ..ball(19, 6, 4, 4, d.sway == 0 ? Tones.mint : Tones.gold)
      ..rect(17, 21, 5, 2, Ink.wood[5]);
    d.eyes(12, 16, 15);
  },
  'agnes_moss': (d) {
    d.legs(5, 14, 26, Tones.stone, Tones.stone, width: 5);
    d.body
      ..form(Tones.stone, (m) {
        m
          ..oval(1, 11, 22, 17, 1)
          ..oval(5, 3, 14, 13, 1);
      }, shade: 2)
      ..form(Tones.leaf, (m) {
        m
          ..oval(4, 2, 16, 6, 1)
          ..rect(5, 5, 2, 5, 1)
          ..rect(17, 5, 2, 4, 1)
          ..oval(1, 12, 8, 5, 1)
          ..oval(15, 12, 8, 5, 1);
      })
      ..dots([(8, 3), (14, 4)], Ink.rose[5])
      ..ball(10, 10, 5, 4, tone(Ink.gray, 4))
      ..line(7, 25, 14, 17 + d.beat, Ink.gold[4])
      ..line(17, 25, 10, 17 + d.sway, Ink.gold[4])
      ..box(8, 22, 9, 6, Tones.wine)
      ..rect(8, 24, 9, 1, Ink.rose[5]);
    d.eyes(9, 15, 8);
  },
  'greta_gargle': (d) {
    d.legs(7, 13, 26, Tones.iron, Tones.iron, width: 4);
    final up = d.sway;
    d.body
      ..shape([(8, 16), (1, 8 - up), (1, 20), (7, 22)], tone(Ink.gray, 2))
      ..shape([(16, 16), (22, 8 - up), (23, 20), (17, 22)], tone(Ink.gray, 2))
      ..ball(6, 14, 12, 14, Tones.stone, shade: 2)
      ..form(Tones.stone, (m) {
        m
          ..oval(5, 5, 14, 11, 1)
          ..poly([(6, 8), (4, 1), (10, 5)], 1)
          ..poly([(18, 8), (20, 1), (14, 5)], 1);
      })
      ..rect(9, 13, 6, 1, Ink.outline)
      ..dots([(9, 14), (14, 14)], Ink.gray[6])
      ..line(16, 21, 16, 12, Ink.mint[2])
      ..rect(14, 12, 3, 2, Ink.gray[6])
      ..box(4, 20, 5, 5, Tones.sky)
      ..rect(3, 21, 1, 3, Ink.blue[4]);
    d.eyes(9, 14, 9, color: d.asleep ? Ink.outline : Ink.gold[3]);
  },
  'boiler_bert': (d) {
    d.legs(6, 14, 27, Tones.iron, Tones.iron, width: 4);
    d.body
      ..path([(4, 17), (1, 17), (1, 24)], Ink.gray[3], thick: 2)
      ..path([(19, 17), (21, 17), (21, 12 + d.sway)], Ink.gray[3], thick: 2)
      ..box(14, 1, 4, 6, Tones.iron)
      ..form(tone(Ink.orange, 1), (m) {
        m
          ..oval(4, 5, 16, 14, 1)
          ..rect(4, 12, 16, 16, 1);
      }, shade: 2)
      ..dots([(5, 19), (8, 19), (11, 19), (14, 19), (17, 19)], Ink.orange[3])
      ..box(8, 21, 8, 5, Tones.iron)
      ..rect(9, 22, 6, 3, Ink.outline)
      ..rect(10, 23 - d.beat, 1, 2, Ink.gold[3])
      ..rect(13, 23, 1, 2, Ink.gold[3])
      ..dots([(6, 9), (17, 14), (16, 8)], Ink.orange[0]);
    d
      ..bigEyes(8, 14, 10)
      ..body.rect(9, 15, 6, 1, Ink.outline);
    if (d.sway == 1) d.body.rect(18, 2, 3, 2, Ink.gray[5]);
  },
  'fern_fuse': (d) {
    for (final (i, x) in [8, 13, 18].indexed) {
      final lift = d.walking && (i + d.frame).isEven ? 1 : 0;
      d.feet.rect(x, 26, 1, 5 - lift, Ink.night[2]);
    }
    final lit = d.asleep
        ? Tones.brass
        : (d.sway == 0 ? Tones.gold : tone(Ink.gold, 4));
    d.body
      ..box(6, 18, 3, 5, Tones.stone)
      ..ball(1, 14, 7, 11, lit)
      ..path([(2, 20), (3, 17), (4, 20)], Ink.orange[1])
      ..ball(7, 13, 13, 15, Tones.leaf, shade: 2)
      ..line(12, 14, 12, 26, Ink.leaf[1])
      ..ball(12, 7, 11, 11, tone(Ink.leaf, 2))
      ..path([(15, 7), (13, 3), (11, 3)], Ink.leaf[4])
      ..path([(18, 7), (20, 3), (22, 3)], Ink.leaf[4]);
    d
      ..bigEyes(14, 19, 10)
      ..body.rect(17, 14, 2, 1, Ink.outline);
  },
};
