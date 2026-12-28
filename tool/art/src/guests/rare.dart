import '../colors.dart';
import 'doll.dart';

final Map<String, DrawDoll> rareGuests = {
  'wendel_howlett': (d) {
    d.legs(7, 13, 26, Tones.wood, Tones.wood, width: 4);
    gown(d, 15, 28, Tones.cloth, flare: 3);
    arms(d, 3, 18, 16, Tones.cloth, Tones.wood, length: 7);
    d.body
      ..poly([(10, 15), (15, 15), (12, 20)], Ink.wood[4])
      ..rect(6, 22, 12, 2, Ink.gray[4])
      ..rect(13, 23, 2, 4, Ink.gray[4])
      ..form(Tones.wood, (m) {
        m
          ..oval(5, 4, 14, 12, 1)
          ..poly([(5, 8), (4, 1), (10, 5)], 1)
          ..poly([(19, 8), (20, 1), (14, 5)], 1);
      })
      ..rect(6, 4, 1, 2, Ink.rose[4])
      ..rect(18, 4, 1, 2, Ink.rose[4])
      ..ball(10, 9, 10, 6, Tones.lightWood)
      ..rect(17, 9, 3, 2, Ink.outline)
      ..rect(12, 13, 6, 1, Ink.wood[1])
      ..px(16, 14, Ink.gray[6]);
    d.eyes(9, 14, 7);
  },
  'yvonne_yeti': (d) {
    d.legs(6, 13, 26, Tones.cloth, Tones.sky, width: 5);
    d.body
      ..form(Tones.cloth, (m) {
        m
          ..oval(2, 10, 20, 19, 1)
          ..oval(5, 4, 14, 14, 1)
          ..oval(1, 14, 6, 13, 1)
          ..oval(17, 14, 6, 13, 1);
      }, shade: 2)
      ..dots([
        (7, 22),
        (8, 23),
        (12, 25),
        (13, 26),
        (16, 21),
        (10, 20),
      ], Ink.gray[4])
      ..oval(7, 8, 10, 8, Ink.blue[4])
      ..rect(2, 26, 3, 1, Ink.blue[3])
      ..rect(19, 26, 3, 1, Ink.blue[3])
      ..form(Tones.gold, (m) {
        m
          ..oval(1, 5, 22, 5, 1)
          ..oval(6, 1, 12, 8, 1);
      })
      ..rect(6, 5, 12, 1, Ink.red[2]);
    d.eyes(10, 14, 10);
    d.body.rect(11, 14, 3, 1, Ink.outline);
  },
  'the_echo_twins': (d) {
    d
      ..floats = true
      ..body.form(tone(Ink.blue, 5 - 1), (m) {
        for (final (x, y) in [(1, 9), (13, 9 + d.sway)]) {
          m
            ..oval(x, y, 10, 12, 1)
            ..rect(x, y + 6, 10, 11, 1)
            ..rect(x + 2, y + 17, 2, 3, 1)
            ..rect(x + 6 + d.sway, y + 17, 2, 3, 1);
        }
        m.rect(10, 20, 4, 2, 1);
      });
    for (final (x, y) in [(1, 9), (13, 9 + d.sway)]) {
      if (d.asleep) {
        d.body
          ..rect(x + 2, y + 6, 2, 1, Ink.outline)
          ..rect(x + 6, y + 6, 2, 1, Ink.outline);
      } else {
        d.body
          ..rect(x + 3, y + 5, 1, 2, Ink.outline)
          ..rect(x + 7, y + 5, 1, 2, Ink.outline);
      }
      d.body
        ..rect(x + 5, y + 9, 1, 1, Ink.blue[1])
        ..form(Tones.wine, (m) {
          m
            ..rect(x + 2, y - 1, 2, 3, 1)
            ..rect(x + 6, y - 1, 2, 3, 1)
            ..rect(x + 4, y, 2, 1, 1);
        });
    }
  },
  'baron_von_nap': (d) {
    d.legs(8, 13, 26, Tones.black, Tones.black);
    final up = d.sway * 2;
    for (final right in [false, true]) {
      int at(int x) => right ? 24 - x : x;
      d.body.shape([
        (at(8), 16),
        (at(1), 7 - up),
        (at(1), 23 - up),
        (at(4), 20),
        (at(6), 25),
      ], Tones.grape);
    }
    d.body
      ..box(7, 15, 10, 12, Tones.wine, shade: 2)
      ..rect(7, 24, 10, 1, Ink.gold[2])
      ..rect(7, 15, 3, 2, Ink.gold[3])
      ..rect(14, 15, 3, 2, Ink.gold[3]);
    head(d, 6, 5, tone(Ink.night, 8));
    d.body
      ..form(Tones.cloth, (m) {
        m
          ..oval(5, 3, 14, 7, 1)
          ..oval(9, 7, 7, 5, 0);
      })
      ..rect(9, 13, 7, 1, Ink.gray[5])
      ..dots([(8, 12), (16, 12)], Ink.gray[5])
      // The medal.
      ..poly([(10, 15), (14, 15), (13, 19), (11, 19)], Ink.blue[3])
      ..ball(8, 18, 8, 8, Tones.gold)
      ..rect(11, 20, 2, 4, Ink.gold[5])
      ..rect(10, 21, 4, 2, Ink.gold[5]);
  },
  'ida_nodd': (d) {
    d.floats = true;
    gown(d, 14, 29, Tones.sky, flare: 3 + d.sway);
    d.body
      ..form(Tones.cloth, (m) {
        for (var x = 4; x < 20; x += 4) {
          m.oval(x, 26, 5, 4, 1);
        }
      })
      ..ball(4, 5, 16, 14, tone(Ink.wood, 3), shade: 2);
    head(d, 6, 6, Tones.ghost);
    d.body
      ..poly([(6, 9), (8, 5), (16, 5), (18, 9), (12, 7)], Ink.wood[3])
      // The sheep.
      ..ball(10, 18, 10, 7, Tones.cloth)
      ..ball(17, 17, 5, 5, Tones.black)
      ..px(20, 19, Ink.gray[6])
      ..rect(12, 24, 1, 2, Ink.night[2])
      ..rect(17, 24, 1, 2, Ink.night[2])
      ..rect(8, 21, 6, 2, Ink.night[8]);
  },
  'max_backwards': (d) {
    d.legs(6, 14, 27, Tones.gold, Tones.brass);
    d.body
      ..form(Tones.gold, (m) {
        m
          ..oval(3, 1, 18, 18, 1)
          ..rect(3, 9, 18, 19, 1);
      })
      ..form((light: Ink.blue[3], mid: Ink.blue[4], dark: Ink.blue[4]), (m) {
        m
          ..oval(5, 3, 14, 14, 1)
          ..rect(5, 9, 14, 17, 1);
      })
      ..rect(11, 1, 2, 2, Ink.red[2])
      // The gentleman.
      ..box(7, 18, 10, 8, Tones.black)
      ..poly([(10, 18), (14, 18), (12, 23)], Ink.gray[6])
      ..ball(8, 9, 8, 9, Tones.skin)
      ..box(8, 4, 8, 5, Tones.black)
      ..rect(7, 9, 10, 1, Ink.night[2])
      ..rect(9, 15, 6, 1, Ink.wood[2]);
    d.eyes(10, 13, 11);
    d.body
      ..line(6, 23, 8 + d.sway, 21, Ink.gray[6])
      ..line(15, 8, 18, 5, Ink.gray[6]);
  },
  'cass_cauldron': (d) {
    d.legs(5, 15, 27, Tones.iron, Tones.iron);
    d.body
      ..ball(7, 7, 10, 10, tone(Ink.leaf, 4))
      ..rect(6, 9, 2, 8, Ink.orange[2])
      ..rect(16, 9, 2, 8, Ink.orange[2])
      ..shape([(7, 8), (14, 0), (16, 2), (17, 8)], Tones.grape)
      ..box(3, 7, 18, 2, Tones.grape)
      ..rect(8, 6, 9, 1, Ink.gold[3])
      ..form(Tones.black, (m) {
        m
          ..oval(2, 15, 20, 15, 1)
          ..rect(1, 17, 22, 3, 1);
      }, shade: 2)
      ..form(Tones.cloth, (m) {
        m
          ..oval(3, 14, 6, 6, 1)
          ..oval(8, 15, 6, 5, 1)
          ..oval(12, 14, 6, 6, 1)
          ..oval(17, 15, 5, 5, 1);
      })
      ..dots([(5, 15), (14, 15)], Ink.rose[5])
      ..dots([
        (3, 11 - d.sway),
        (20, 12 + d.sway),
        (21, 5 + d.sway),
      ], Ink.gray[6])
      ..rect(5, 23, 1, 4, Ink.night[5]);
    d
      ..eyes(10, 14, 10)
      ..blush(8, 15, 13);
  },
  'gourdon_glow': (d) {
    d.legs(8, 13, 25, Tones.navy, Tones.leaf, shoeHeight: 4);
    d.body
      ..box(7, 16, 10, 11, Tones.leaf, shade: 2)
      ..box(8, 20, 8, 7, Tones.navy)
      ..rect(8, 16, 1, 5, Ink.blue[2])
      ..rect(15, 16, 1, 5, Ink.blue[2]);
    arms(d, 4, 17, 17, Tones.leaf, Tones.wood);
    d.body
      ..form(Tones.orange, (m) {
        m
          ..oval(3, 5, 10, 12, 1)
          ..oval(11, 5, 10, 12, 1)
          ..oval(7, 4, 10, 13, 1);
      }, shade: 2)
      ..rect(8, 6, 1, 9, Ink.orange[1])
      ..rect(16, 6, 1, 9, Ink.orange[1])
      ..box(11, 1, 3, 4, Tones.leaf);
    final light = d.sway == 0 ? Ink.gold[4] : Ink.gold[3];
    if (d.asleep) {
      d.body
        ..rect(6, 10, 4, 1, light)
        ..rect(14, 10, 4, 1, light);
    } else {
      d.body
        ..poly([(6, 11), (8, 7), (10, 11)], light)
        ..poly([(14, 11), (16, 7), (18, 11)], light);
    }
    d.body
      ..rect(7, 13, 10, 2, light)
      ..rect(9, 13, 1, 1, Ink.orange[1])
      ..rect(13, 14, 1, 1, Ink.orange[1])
      // A watering can.
      ..box(17, 23, 6, 5, Tones.stone);
  },
  'wanda_wisp': (d) {
    d
      ..floats = true
      ..body.form(Tones.blue, (m) {
        m
          ..oval(5, 6, 14, 15, 1)
          ..poly([(6, 12), (8 - d.sway, 2), (12, 7)], 1)
          ..poly([(10, 8), (14 + d.sway, 1), (16, 8)], 1)
          ..poly([(15, 9), (19, 4 + d.sway), (19, 14)], 1);
      }, shade: 2)
      ..body.oval(8, 10, 8, 9, Ink.blue[5])
      ..body.form(Tones.wood, (m) {
        m
          ..poly([(7, 18), (17, 18), (20, 29), (4 - d.sway, 29)], 1)
          ..oval(5, 16, 14, 5, 1);
      }, shade: 2)
      ..body.rect(11, 18, 3, 2, Ink.gold[3])
      ..body.box(12, 21, 9, 6, Tones.bone)
      ..body.path([(14, 25), (16, 23), (19, 24)], Ink.red[2]);
    d.eyes(10, 14, 12);
  },
  'orla_nightjar': (d) {
    d.legs(9, 13, 21, Tones.orange, Tones.orange, width: 1);
    d.body
      ..form(tone(Ink.night, 7), (m) {
        m
          ..oval(3, 13, 16, 10, 1)
          ..poly([(5, 15), (1, 21), (7, 21)], 1);
      }, shade: 2)
      ..line(6, 18, 13, 19, Ink.night[5])
      ..form(tone(Ink.night, 8), (m) {
        m
          ..path([(15, 17), (16, 12), (13, 8)], 1, thick: 3)
          ..oval(10, 3, 9, 7, 1);
      })
      ..path([(11, 4), (7, 2), (5, 4)], Ink.night[3])
      ..rect(18, 6, 4, 1, Ink.gold[3])
      ..rect(18, 7, 3, 1, Ink.gold[2]);
    d.eyes(15, 15, 5);
    // The telescope under a wing.
    d.body
      ..form(Tones.gold, (m) {
        m
          ..line(8, 19, 17, 15 - d.sway, 1, thick: 3)
          ..line(16, 14 - d.sway, 19, 13 - d.sway, 1, thick: 4);
      })
      ..rect(9, 17, 4, 5, Ink.night[7]);
  },
  'something_called_tim': (d) {
    final wave = d.sway;
    d.body
      ..form(Tones.purple, (m) {
        m
          ..path([(8, 19), (6, 13), (4 - wave, 9), (2, 9)], 1, thick: 3)
          ..path([(11, 19), (11, 12), (12 - wave, 9)], 1, thick: 4)
          ..path([(15, 19), (18, 14), (18 + wave, 10), (20, 8)], 1, thick: 3);
      })
      ..dots([(5, 11), (7, 16), (18, 14), (17, 17)], Ink.rose[5])
      ..box(8 - wave, 7, 11, 2, Tones.black)
      ..form(Tones.black, (m) {
        m
          ..oval(10 - wave, 2, 7, 7, 1)
          ..rect(10 - wave, 5, 7, 2, 1);
      })
      ..rect(10 - wave, 6, 7, 1, Ink.red[2])
      ..form(Tones.wood, (m) {
        m
          ..rect(4, 18, 16, 12, 1)
          ..rect(3, 20, 18, 7, 1);
      }, shade: 2)
      ..rect(4, 20, 16, 1, Ink.gray[4])
      ..rect(4, 27, 16, 1, Ink.gray[4])
      ..rect(9, 18, 1, 12, Ink.wood[2])
      ..rect(15, 18, 1, 12, Ink.wood[2]);
    d.eyes(12, 15, 11);
    if (d.walking) d.body.px(12, 30, Ink.wood[1]);
  },
  'vera_vault': (d) {
    d.legs(5, 14, 27, Tones.iron, Tones.black, width: 4);
    d.body
      ..box(2, 6, 20, 22, tone(Ink.gray, 3), shade: 2)
      ..box(4, 8, 16, 18, tone(Ink.gray, 4))
      ..rect(1, 10, 2, 4, Ink.gold[2])
      ..rect(1, 20, 2, 4, Ink.gold[2])
      ..dots([(3, 7), (20, 7), (3, 26), (20, 26)], Ink.gray[6])
      ..ball(8, 14, 8, 8, Tones.gold)
      ..rect(11 + d.sway, 15, 1, 3, Ink.outline)
      ..rect(9, 24, 6, 1, Ink.outline)
      ..rect(7, 9, 4, 1, Ink.gray[2])
      ..rect(14, 9, 4, 1, Ink.gray[2]);
    d.bigEyes(7, 15, 11);
  },
};
