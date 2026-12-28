import '../colors.dart';
import 'doll.dart';

final Map<String, DrawDoll> commonGuests = {
  'barnaby_sheet': (d) {
    ghostBody(d, Tones.ghost, top: 8);
    d.body
      ..rect(6, 20, 5, 4, Ink.rose[4])
      ..rect(7, 21, 1, 1, Ink.rose[6])
      ..rect(9, 22, 1, 1, Ink.rose[6])
      ..rect(14, 12, 4, 4, Ink.mint[2])
      ..rect(14, 13, 4, 1, Ink.mint[1])
      ..rect(14, 22, 4, 3, Ink.gold[3]);
    d
      ..bigEyes(8, 13, 14)
      ..blush(6, 15, 18);
  },
  'mothilda': (d) {
    d.floats = true;
    final up = d.beat == 1 && !d.asleep ? 3 : 0;
    for (final right in [false, true]) {
      int at(int x) => right ? 24 - x : x;
      d.body
        ..shape([
          (at(11), 17),
          (at(5), 9 - up),
          (at(1), 10 - up),
          (at(1), 18 - up),
          (at(6), 21),
        ], tone(Ink.night, 7))
        ..shape([
          (at(11), 18),
          (at(3), 21),
          (at(4), 27),
          (at(9), 26),
        ], tone(Ink.night, 6))
        ..rect(right ? 19 : 3, 13 - up, 2, 3, Ink.gold[4]);
    }
    d.body
      ..ball(7, 16, 10, 13, tone(Ink.gray, 5), shade: 2)
      ..ball(6, 6, 12, 11, tone(Ink.gray, 5))
      ..path([(9, 7), (7, 3), (4, 3), (3, 5)], Ink.gray[3])
      ..path([(14, 7), (16, 3), (19, 3), (20, 5)], Ink.gray[3])
      ..box(7, 16, 10, 3, Tones.red)
      ..box(14, 18, 3, 7, Tones.red);
    d
      ..bigEyes(8, 14, 9)
      ..blush(7, 15, 13);
  },
  'count_snoozula': (d) {
    d.legs(8, 13, 26, Tones.sky, Tones.wine);
    d.body
      ..shape([(6, 14), (18, 14), (21, 25), (3, 25)], Tones.wine)
      ..box(8, 15, 8, 12, Tones.sky);
    for (var x = 9; x < 16; x += 2) {
      d.body.rect(x, 16, 1, 11, Ink.gray[6]);
    }
    d.body
      ..shape([(5, 10), (8, 15), (5, 17)], Tones.red)
      ..shape([(19, 10), (16, 15), (19, 17)], Tones.red);
    head(d, 6, 4, tone(Ink.night, 8));
    d.body
      ..poly([(6, 8), (8, 3), (16, 3), (18, 8), (12, 6)], Ink.night[2])
      ..rect(5, 9, 1, 3, Ink.night[8])
      ..rect(18, 9, 1, 3, Ink.night[8])
      ..px(10, 13, Ink.gray[6])
      ..px(13, 13, Ink.gray[6]);
  },
  'sir_rustleby': (d) {
    d.legs(7, 13, 24, Tones.stone, Tones.pink, width: 4, shoeHeight: 3);
    for (final x in [8, 14]) {
      d.feet
        ..rect(x, 25, 1, 3, Ink.rose[6])
        ..rect(x + 2, 25, 1, 3, Ink.rose[6]);
    }
    d.body
      ..box(7, 14, 10, 11, Tones.stone, shade: 2)
      ..rect(11, 15, 1, 9, Ink.gray[5])
      ..ball(3, 14, 6, 5, tone(Ink.gray, 4))
      ..ball(15, 14, 6, 5, tone(Ink.gray, 4))
      ..box(4, 18, 3, 6, Tones.stone)
      ..box(17, 18, 3, 6, Tones.stone)
      ..form(tone(Ink.gray, 4), (m) {
        m
          ..oval(6, 3, 12, 10, 1)
          ..rect(6, 8, 12, 6, 1);
      })
      ..rect(8, 8, 9, 3, Ink.outline)
      ..rect(12, 11, 1, 3, Ink.gray[2])
      ..form(Tones.red, (m) => m.line(12, 2, 6, 5, 1, thick: 2));
    d.eyes(10, 14, 8, color: d.asleep ? Ink.gray[2] : Ink.gold[3]);
  },
  'wick': (d) {
    d.legs(7, 13, 27, Tones.cloth, Tones.bone, width: 4);
    d.body
      ..box(7, 13, 10, 15, Tones.bone, shade: 2)
      ..ball(6, 12, 12, 4, Tones.bone)
      ..rect(7, 15, 2, 5, Ink.gray[6])
      ..rect(15, 15, 2, 3, Ink.gray[6])
      ..rect(12, 9, 1, 4, Ink.outline)
      ..form(Tones.orange, (m) {
        m
          ..oval(9, 4 + d.beat, 7, 8 - d.beat, 1)
          ..rect(12 - d.sway, 2, 2, 4, 1);
      })
      ..rect(11, 7, 3, 4, Ink.gold[4]);
    d
      ..eyes(10, 14, 19)
      ..blush(8, 14, 22);
    d.body.rect(11, 23, 3, 1, Ink.outline);
  },
  'mabel_bones': (d) {
    d.legs(9, 13, 27, Tones.bone, Tones.pink, width: 2);
    gown(d, 14, 28, Tones.pink, flare: 2);
    arms(d, 5, 16, 15, Tones.pink, Tones.bone, length: 7);
    d.body
      ..rect(11, 15, 2, 12, Ink.rose[6])
      ..rect(7, 21, 10, 1, Ink.rose[3]);
    skull(d, 7, 5);
    for (final (x, y) in [(5, 5), (8, 2), (13, 2), (16, 5)]) {
      d.body
        ..ball(x, y, 4, 4, Tones.mint)
        ..px(x + 1, y + 1, Ink.rose[4]);
    }
  },
  'tuft': (d) {
    d.legs(8, 13, 28, Tones.stone, Tones.stone);
    final droop = d.asleep ? 3 : d.sway;
    d.body
      ..form(tone(Ink.gray, 4), (m) {
        m
          ..oval(6, 5 + droop, 5, 14, 1)
          ..oval(13, 4 + droop, 5, 14, 1);
      })
      ..rect(8, 8 + droop, 1, 7, Ink.rose[5])
      ..rect(15, 7 + droop, 1, 7, Ink.rose[5])
      ..ball(3, 14, 18, 15, tone(Ink.gray, 4), shade: 2)
      ..dots([
        (2, 20),
        (3, 16),
        (21, 19),
        (20, 25),
        (4, 27),
        (6, 25),
        (17, 17),
        (9, 26),
      ], Ink.gray[5]);
    d
      ..bigEyes(8, 14, 18)
      ..blush(6, 16, 22);
    d.body.rect(11, 22, 2, 1, Ink.rose[4]);
  },
  'gus_gloom': (d) {
    d
      ..floats = true
      ..body.form(tone(Ink.gray, 3), (m) {
        m
          ..oval(2, 10, 12, 11, 1)
          ..oval(6, 5, 13, 14, 1)
          ..oval(11, 10, 12, 11, 1);
      }, shade: 2)
      ..body.dots([
        for (final (i, x) in [5, 9, 13].indexed) ...[
          (x, 23 + (d.frame + i) % 3 * 2),
          (x, 24 + (d.frame + i) % 3 * 2),
        ],
      ], Ink.blue[4])
      ..body.box(15, 23, 8, 6, Tones.wood)
      ..body.rect(18, 21, 2, 2, Ink.wood[4])
      ..body.rect(18, 25, 2, 1, Ink.gold[3])
      ..eyes(9, 14, 13);
    d.body
      ..rect(7, 11, 3, 1, Ink.gray[1])
      ..rect(14, 11, 3, 1, Ink.gray[1])
      ..dots([(10, 18), (11, 17), (12, 17), (13, 18)], Ink.outline);
  },
  'old_creak': (d) {
    d.legs(8, 13, 26, Tones.darkWood, Tones.darkWood);
    final lean = d.walking ? d.sway : 0;
    d.body
      ..shape(
        [(7 + lean, 2), (17 + lean, 3), (17, 27), (7, 27)],
        Tones.wood,
        shade: 2,
      )
      ..rect(9, 5, 1, 5, Ink.wood[2])
      ..rect(14, 18, 1, 7, Ink.wood[2])
      ..rect(9, 20, 1, 5, Ink.wood[2])
      ..rect(12, 3, 1, 4, Ink.wood[2])
      ..rect(8, 24, 2, 2, Ink.gray[4])
      ..rect(8, 4, 1, 1, Ink.gray[5]);
    if (d.asleep) {
      d.body
        ..rect(8, 13, 3, 1, Ink.wood[0])
        ..rect(13, 13, 3, 1, Ink.wood[0]);
    } else {
      d.body
        ..oval(8, 10, 4, 5, Ink.wood[1])
        ..oval(13, 10, 4, 5, Ink.wood[1])
        ..rect(10, 12, 1, 1, Ink.gold[4])
        ..rect(15, 12, 1, 1, Ink.gold[4]);
    }
    d.body.rect(11, 17, 3, 1, Ink.wood[0]);
  },
  'nettie_web': (d) {
    const socks = [
      [0xFFC65F80, 0xFFE8E4FF],
      [0xFF7FD1A0, 0xFFE8E4FF],
      [0xFFFFC857, 0xFFE8E4FF],
      [0xFF5F9BE0, 0xFFE8E4FF],
    ];
    for (var i = 0; i < 4; i++) {
      final lift = d.walking && (i + d.frame).isEven ? 2 : 0;
      for (final right in [false, true]) {
        final near = right ? 14 : 9;
        final knee = right
            ? 17 + i * 2 - (i > 2 ? 1 : 0)
            : 6 - i * 2 + (i > 2 ? 1 : 0);
        final foot = right
            ? 13 + i * 3 - (i > 1 ? 1 : 0)
            : 9 - i * 3 + (i > 1 ? 1 : 0);
        d.feet
          ..line(near, 22, knee, 17 + i, Ink.night[4])
          ..line(knee, 17 + i, foot, 25 - lift, Ink.night[4]);
        for (var y = 25; y < 31; y++) {
          d.feet.rect(foot, y - lift, 2, 1, socks[i][y % 2]);
        }
      }
    }
    d.body
      ..ball(5, 12, 14, 13, tone(Ink.night, 5), shade: 2)
      ..ball(6, 5, 12, 11, tone(Ink.night, 6))
      ..form(Tones.gold, (m) {
        m
          ..oval(6, 7, 6, 6, 1)
          ..oval(12, 7, 6, 6, 1);
      })
      ..rect(8, 9, 2, 2, Ink.gray[6])
      ..rect(14, 9, 2, 2, Ink.gray[6]);
    d.eyes(9, 14, 9);
    d.body.rect(11, 13, 2, 1, Ink.outline);
  },
  'wrapsody': (d) {
    d.legs(8, 13, 25, Tones.bone, Tones.bone);
    d.body
      ..box(7, 14, 10, 12, Tones.bone, shade: 2)
      ..ball(6, 4, 12, 11, Tones.bone);
    arms(d, 4, 17, 15, Tones.bone, Tones.bone);
    for (final (x, y, w) in [
      (8, 6, 8),
      (7, 12, 10),
      (8, 17, 6),
      (10, 20, 7),
      (8, 23, 6),
    ]) {
      d.body.line(x, y, x + w - 1, y + 1, Ink.gold[4]);
    }
    d.body
      ..rect(8, 8, 9, 3, Ink.wood[0])
      ..path([(5, 9), (6, 4), (9, 2), (15, 2), (18, 4), (18, 9)], Ink.rose[3])
      ..box(4, 7, 3, 5, Tones.red)
      ..box(17, 7, 3, 5, Tones.red)
      ..path([(6, 24), (3, 26 + d.sway), (2, 29)], Ink.gold[5], thick: 2);
    d.eyes(10, 14, 8, color: Ink.gold[4]);
  },
  'dozer': (d) {
    d.legs(7, 13, 27, Tones.black, Tones.black, width: 4);
    d.body
      ..ball(3, 13, 18, 16, Tones.iron, shade: 2)
      ..ball(7, 18, 10, 10, tone(Ink.gray, 4))
      ..ball(5, 6, 14, 12, Tones.cloth)
      ..poly([(7, 7), (10, 7), (10, 15), (7, 15)], Ink.night[1])
      ..poly([(14, 7), (17, 7), (17, 15), (14, 15)], Ink.night[1])
      ..rect(11, 14, 3, 2, Ink.outline)
      ..shape([(4, 9), (8, 3), (17, 2), (20, 9)], Tones.blue)
      ..form(Tones.blue, (m) => m.path([(6, 5), (3, 8), (3, 12)], 1, thick: 2))
      ..rect(4, 8, 16, 2, Ink.gray[6])
      ..ball(1, 12 + d.sway, 4, 4, Tones.cloth);
    d.eyes(8, 15, 11, color: Ink.gray[6]);
  },
  'dot_dreadful': (d) {
    for (final (i, x) in [5, 11, 17].indexed) {
      final lift = d.walking && (i + d.frame).isEven ? 1 : 0;
      d.feet.rect(x, 26, 2, 5 - lift, Ink.night[2]);
    }
    d.body
      ..ball(2, 13, 20, 16, Tones.red, shade: 2)
      ..rect(11, 14, 1, 14, Ink.night[1])
      ..oval(5, 21, 4, 4, Ink.night[1])
      ..oval(14, 23, 4, 4, Ink.night[1])
      ..oval(16, 17, 3, 3, Ink.night[1])
      ..form(Tones.black, (m) => m.oval(6, 11, 12, 9, 1))
      ..shape([(6, 11), (13, 1), (16, 3), (18, 11)], Tones.grape)
      ..box(2, 10, 20, 3, Tones.grape)
      ..rect(7, 8, 10, 2, Ink.gold[3]);
    d.eyes(9, 14, 14, color: Ink.gray[6]);
  },
  'beauregard_boo': (d) {
    d
      ..floats = true
      ..body.form(Tones.ghost, (m) {
        m
          ..oval(2, 5, 20, 20, 1)
          ..rect(2, 14, 20, 10, 1);
        for (var i = 0; i < 5; i++) {
          m.rect(2 + i * 4, 23, 4, (i + d.sway).isEven ? 6 : 3, 1);
        }
      }, shade: 2)
      ..eyes(9, 15, 12);
    d.body
      ..path([
        (13, 10),
        (17, 10),
        (18, 11),
        (18, 14),
        (17, 15),
        (14, 15),
        (13, 14),
        (13, 10),
      ], Ink.gold[3])
      ..path([(18, 15), (19, 19)], Ink.gold[2])
      ..rect(10, 17, 4, 1, Ink.outline);
    bowTie(d.body, 12, 21, Ink.red[2]);
  },
  'squeakley': (d) {
    d.legs(9, 13, 28, tone(Ink.gray, 4), Tones.pink);
    d.body
      ..path([(8, 26), (4, 28), (2, 26 - d.sway)], Ink.rose[5])
      ..box(7, 20, 10, 9, Tones.red)
      ..dots([(12, 22), (12, 24), (12, 26)], Ink.gold[3])
      ..ball(3, 12, 6, 6, Tones.pink)
      ..ball(15, 12, 6, 6, Tones.pink)
      ..ball(6, 12, 12, 10, tone(Ink.gray, 4))
      ..rect(18, 17, 2, 2, Ink.rose[4])
      ..box(8, 10, 8, 3, Tones.red)
      ..rect(8, 12, 8, 1, Ink.gold[3])
      // The bags.
      ..box(4, 6, 15, 4, Tones.wood)
      ..rect(10, 7, 3, 1, Ink.gold[3])
      ..box(6, 3, 10, 3, Tones.leaf)
      ..box(8, 1, 7, 2, Tones.purple);
    d.eyes(10, 15, 16);
  },
  'puddle': (d) {
    final flat = d.walking ? d.beat : d.sway;
    d.body
      ..form(Tones.blue, (m) {
        m
          ..oval(3 - flat, 14 + flat, 18 + flat * 2, 16, 1)
          ..rect(2 - flat, 24, 20 + flat * 2, 6, 1);
      }, shade: 2)
      ..rect(5, 18, 2, 4, Ink.blue[5])
      ..rect(7, 17, 2, 1, Ink.blue[5])
      // The duck.
      ..ball(7, 9, 10, 7, Tones.gold)
      ..ball(11, 4, 7, 7, Tones.gold)
      ..rect(18, 7, 2, 2, Ink.orange[2])
      ..px(15, 6, Ink.outline);
    d
      ..bigEyes(8, 14, 20)
      ..blush(6, 16, 24);
    d.body.rect(11, 24, 2, 1, Ink.outline);
  },
  'ledger': (d) {
    d.legs(8, 13, 28, Tones.brass, Tones.brass);
    d.body
      ..form(Tones.wood, (m) {
        m
          ..oval(4, 5, 16, 24, 1)
          ..poly([(4, 3), (8, 7), (4, 12)], 1)
          ..poly([(20, 3), (16, 7), (20, 12)], 1);
      }, shade: 2)
      ..oval(8, 17, 8, 11, Ink.wood[5])
      ..dots([(10, 21), (13, 21), (11, 24), (14, 24), (9, 24)], Ink.wood[3])
      ..oval(5, 7, 7, 7, Ink.gold[4])
      ..oval(12, 7, 7, 7, Ink.gold[4])
      ..poly([(11, 11), (14, 11), (12, 15)], Ink.orange[2])
      ..box(1, 17, 7, 9, Tones.wine)
      ..rect(2, 18, 1, 7, Ink.gold[4])
      ..rect(4, 20, 3, 1, Ink.gold[3]);
    d.bigEyes(8, 14, 9);
    bowTie(d.body, 12, 17, Ink.blue[3]);
  },
  'crumb': (d) {
    d.legs(8, 13, 26, Tones.wood, Tones.wood, width: 2);
    d.body
      ..form(Tones.lightWood, (m) {
        m
          ..oval(3, 6, 11, 10, 1)
          ..oval(10, 6, 11, 10, 1)
          ..rect(4, 11, 16, 16, 1);
      }, shade: 2)
      ..form(tone(Ink.gold, 4), (m) {
        m
          ..oval(5, 8, 8, 8, 1)
          ..oval(11, 8, 8, 8, 1)
          ..rect(6, 12, 12, 13, 1);
      })
      ..path([(8, 19), (10, 21), (14, 21), (16, 19)], Ink.wood[1]);
    d.eyes(9, 14, 14, color: Ink.wood[1]);
    d.body
      ..rect(1, 17 + d.sway, 3, 2, Ink.wood[4])
      ..rect(20, 18 - d.sway, 3, 2, Ink.wood[4]);
  },
  'aunt_kettle': (d) {
    d.legs(8, 13, 27, Tones.brass, Tones.wood);
    d.body
      ..form(Tones.wood, (m) {
        m
          ..oval(5, 3, 13, 12, 1)
          ..oval(7, 5, 9, 9, 0);
      })
      ..shape([(17, 17), (22, 11), (23, 13), (19, 23)], Tones.orange)
      ..ball(3, 10, 17, 18, Tones.orange, shade: 2)
      ..box(8, 9, 7, 3, Tones.brass)
      ..rect(11, 7, 2, 2, Ink.outline)
      ..form(Tones.cloth, (m) {
        m.poly([(3, 19), (20, 19), (18, 25), (12, 28), (5, 25)], 1);
      })
      ..dots([
        for (var x = 5; x < 19; x += 2) (x, 21 + x % 4 ~/ 2),
      ], Ink.rose[4])
      ..rect(5, 13, 1, 4, Ink.orange[3])
      ..rect(22 - d.beat, 7, 1, 2, Ink.gray[5]);
    d
      ..eyes(9, 14, 14)
      ..blush(7, 15, 17);
  },
  'sprout': (d) {
    d.legs(8, 13, 27, Tones.cloth, Tones.wood);
    d.body
      ..form(Tones.leaf, (m) {
        m
          ..line(12, 14, 6 - d.sway, 5, 1, thick: 3)
          ..line(11, 14, 11, 2, 1, thick: 3)
          ..line(11, 14, 17 + d.sway, 5, 1, thick: 3);
      })
      ..form(Tones.cloth, (m) {
        m
          ..oval(4, 12, 16, 14, 1)
          ..poly([(7, 24), (17, 24), (13, 30), (11, 30)], 1);
      }, shade: 2);
    for (var y = 12; y < 18; y++) {
      for (var x = 0; x < 24; x++) {
        final color = d.body.get(x, y);
        if (color == Ink.gray[5]) d.body.px(x, y, Ink.rose[5]);
        if (color == Ink.gray[4]) d.body.px(x, y, Ink.rose[4]);
        if (color == Ink.gray[6]) d.body.px(x, y, Ink.rose[6]);
      }
    }
    d
      ..bigEyes(8, 13, 17)
      ..blush(6, 15, 21);
  },
  'mr_slowcombe': (d) {
    final stretch = d.walking ? d.sway : 0;
    d.body
      ..form(tone(Ink.wood, 4), (m) {
        m
          ..rect(2 - stretch, 26, 20 + stretch, 4, 1)
          ..rect(17, 16, 5, 13, 1);
      })
      ..rect(17, 12, 1, 4, Ink.wood[4])
      ..rect(21, 11, 1, 5, Ink.wood[4])
      ..rect(16, 10, 3, 3, Ink.gray[6])
      ..rect(20, 9, 3, 3, Ink.gray[6])
      // The house.
      ..box(3, 16, 13, 11, Tones.cloth, shade: 2)
      ..shape([(1, 16), (9, 7), (18, 16)], Tones.red)
      ..rect(13, 7, 2, 5, Ink.gray[3])
      ..rect(5, 19, 4, 4, Ink.gold[3])
      ..rect(7, 19, 1, 4, Ink.wood[2])
      ..box(11, 20, 4, 7, Tones.wood);
    if (d.asleep) {
      d.body
        ..rect(16, 11, 3, 1, Ink.outline)
        ..rect(20, 10, 3, 1, Ink.outline);
    } else {
      d.body
        ..rect(18, 11, 1, 1, Ink.outline)
        ..rect(22, 10, 1, 1, Ink.outline);
    }
    d.body.rect(20, 20, 2, 1, Ink.outline);
  },
  'gnorman': (d) {
    d.legs(8, 12, 27, Tones.navy, Tones.wood);
    d.body
      ..box(6, 19, 11, 10, Tones.navy, shade: 2)
      ..rect(6, 24, 11, 2, Ink.wood[1])
      ..rect(10, 24, 3, 2, Ink.gold[3])
      ..ball(6, 11, 11, 9, Tones.skin)
      ..shape([(6, 15), (17, 15), (15, 22), (11, 25), (8, 22)], Tones.cloth)
      ..shape([(4, 13), (10, 1), (13, 1), (19, 13)], Tones.red, shade: 2)
      ..ball(10, 14, 4, 3, Tones.pink)
      ..line(18, 27, 21, 5, Ink.wood[4])
      ..rect(22, 6, 1, 9 + d.sway, Ink.gray[5])
      ..rect(21, 15 + d.sway, 2, 2, Ink.gray[4])
      ..rect(16, 20, 4, 2, Ink.skin[2]);
    d.eyes(9, 14, 12);
  },
  'flapjack': (d) {
    d.legs(9, 13, 28, Tones.black, Tones.black, width: 2);
    d.body
      ..form(tone(Ink.purple, 1), (m) {
        m
          ..poly([(5, 4), (10, 9), (5, 13)], 1)
          ..poly([(19, 4), (14, 9), (19, 13)], 1)
          ..oval(5, 6, 14, 12, 1);
      })
      ..form(tone(Ink.night, 3), (m) {
        m
          ..poly([(11, 15), (4, 14), (3, 22), (8, 29), (12, 27)], 1)
          ..poly([(12, 15), (20, 14), (21, 22), (16, 29), (11, 27)], 1);
      }, shade: 2)
      ..line(12, 16, 12, 27, Ink.night[1])
      ..line(5, 16, 9, 27, Ink.night[2])
      ..line(19, 16, 15, 27, Ink.night[2])
      ..box(5, 9, 14, 5, Tones.purple)
      ..path([(7, 11), (8, 12), (10, 12), (11, 11)], Ink.outline)
      ..path([(13, 11), (14, 12), (16, 12), (17, 11)], Ink.outline)
      ..px(10, 15, Ink.gray[6])
      ..px(13, 15, Ink.gray[6]);
    if (!d.asleep && d.sway == 1) {
      d.body
        ..rect(1, 17, 3, 3, Ink.night[3])
        ..rect(20, 17, 3, 3, Ink.night[3]);
    }
  },
  'morris_mold': (d) {
    final flat = d.walking ? d.beat : d.sway;
    d.body
      ..form(Tones.leaf, (m) {
        m
          ..oval(3 - flat, 10 + flat, 18 + flat * 2, 20 - flat, 1)
          ..rect(4 - flat, 25, 16 + flat * 2, 5, 1)
          ..oval(5, 7 + flat, 6, 6, 1)
          ..oval(14, 8 + flat, 5, 6, 1);
      }, shade: 2)
      ..dots([
        (7, 9),
        (16, 11),
        (5, 17),
        (18, 25),
        (7, 26),
        (17, 15),
      ], Ink.leaf[5])
      ..rect(6, 24, 2, 2, Ink.leaf[4])
      ..rect(15, 27, 2, 1, Ink.leaf[4]);
    d.bigEyes(8, 14, 15);
    d.body
      ..rect(8, 20, 8, 2, Ink.wood[1])
      ..dots([(6, 20), (5, 19), (5, 18), (7, 21)], Ink.wood[1])
      ..dots([(17, 20), (18, 19), (18, 18), (16, 21)], Ink.wood[1]);
  },
};
