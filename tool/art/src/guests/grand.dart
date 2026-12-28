import '../colors.dart';
import 'doll.dart';

/// Epic and legendary guests.
final Map<String, DrawDoll> grandGuests = {
  'duchess_ottoline': (d) {
    d.floats = true;
    d.body
      ..form(Tones.purple, (m) {
        m
          ..poly([(8, 7), (16, 7), (15, 15), (22, 29), (2, 29), (9, 15)], 1)
          ..oval(4, 7, 6, 6, 1)
          ..oval(14, 7, 6, 6, 1);
      }, shade: 2)
      ..form(Tones.cloth, (m) => m.oval(7, 4, 10, 5, 1))
      ..rect(11, 9, 2, 2, Ink.gold[3])
      ..poly([(12, 17), (17, 29), (7, 29)], Ink.purple[3]);
    for (var x = 3; x < 21; x += 3) {
      d.body.rect(x, 28, 2, 1, Ink.gold[3]);
    }
    // The cushion and her head, which is fast asleep half the time.
    d.body
      ..box(5, 22, 14, 4, Tones.wine)
      ..rect(4, 23, 1, 2, Ink.gold[3])
      ..rect(19, 23, 1, 2, Ink.gold[3])
      ..ball(7, 11, 10, 7, Tones.cloth)
      ..ball(8, 14, 8, 8, Tones.ghost)
      ..rect(10, 10, 4, 2, Ink.gold[3])
      ..rect(11, 20, 2, 1, Ink.rose[4]);
    d
      ..eyes(10, 14, 17)
      ..glow = Ink.purple[2];
  },
  'the_midnight_express': (d) {
    final turn = d.beat;
    d.body
      ..form(Tones.navy, (m) {
        m
          ..rect(2, 9, 8, 16, 1)
          ..rect(8, 14, 13, 11, 1);
      }, shade: 2)
      ..box(1, 7, 10, 3, Tones.wine)
      ..rect(4, 12, 4, 5, Ink.gold[3])
      ..box(15, 9, 3, 6, Tones.black)
      ..rect(14, 8, 5, 2, Ink.gold[2])
      ..rect(8, 21, 13, 1, Ink.gold[2])
      ..ball(11, 15, 5, 5, Tones.gold)
      ..ball(17, 15, 5, 5, Tones.gold)
      ..poly([(20, 24), (22, 29), (17, 29)], Ink.gray[3]);
    // Sleepy lids over the headlamps.
    if (d.asleep) {
      d.body
        ..rect(11, 15, 5, 4, Ink.blue[1])
        ..rect(17, 15, 5, 4, Ink.blue[1]);
    } else {
      d.body
        ..rect(11, 15, 5, 2, Ink.blue[1])
        ..rect(17, 15, 5, 2, Ink.blue[1])
        ..rect(14, 17, 1, 2, Ink.outline)
        ..rect(20, 17, 1, 2, Ink.outline);
    }
    for (final x in [2, 8, 13]) {
      d.feet
        ..ball(x, 24, 6, 6, Tones.red)
        ..rect(
          turn == 0 ? x + 2 : x + 1,
          turn == 0 ? 25 : 26,
          1,
          1,
          Ink.gold[4],
        );
    }
    d.body
      ..ball(12 - d.frame % 4, 4 - d.frame % 3, 5, 4, Tones.cloth)
      ..rect(16, 5, 2, 2, Ink.gray[5]);
    d.glow = Ink.blue[2];
  },
  'sandy_dunmore': (d) {
    d.floats = true;
    d.body
      ..form(Tones.gold, (m) {
        m
          ..oval(5, 2, 13, 14, 1)
          ..poly([(7, 11), (16, 11), (21, 26), (3, 26)], 1)
          ..rect(3 + d.sway, 26, 5, 2, 1)
          ..rect(10, 26, 4, 3 - d.sway, 1)
          ..rect(16 - d.sway, 26, 4, 2, 1);
      }, shade: 2)
      ..oval(7, 5, 9, 9, Ink.gold[0])
      ..dots([(6, 18), (9, 22), (6, 24), (17, 23), (8, 16)], Ink.gold[1])
      ..dots([(4, 29), (9, 28 + d.sway), (15, 29), (20, 28)], Ink.gold[3])
      // The hourglass.
      ..rect(13, 15, 8, 2, Ink.wood[3])
      ..rect(13, 25, 8, 2, Ink.wood[3])
      ..poly([(14, 17), (20, 17), (17, 21)], Ink.blue[5])
      ..poly([(17, 20), (20, 25), (14, 25)], Ink.blue[5])
      ..rect(16, 19, 3, 1, Ink.gold[2])
      ..rect(17, 20, 1, 4, Ink.gold[2])
      ..rect(15, 24, 5, 1, Ink.gold[2]);
    d
      ..eyes(10, 14, 8, color: Ink.gold[5])
      ..glow = Ink.gold[2];
  },
  'king_crumpet': (d) {
    d.legs(8, 13, 27, Tones.bone, Tones.brass);
    gown(d, 15, 28, Tones.red);
    d.body
      ..box(8, 16, 8, 12, Tones.gold)
      ..rect(11, 17, 2, 10, Ink.gold[1])
      ..form(Tones.cloth, (m) => m.oval(4, 14, 16, 5, 1))
      ..dots([(6, 16), (10, 17), (14, 17), (18, 16)], Ink.outline);
    skull(d, 7, 6);
    d.body.rect(6, 6, 12, 2, Ink.gold[3]);
    for (final x in [6, 11, 16]) {
      d.body
        ..rect(x, 3, 3, 1, Ink.gray[5])
        ..rect(x, 1, 1, 2, Ink.gray[5])
        ..rect(x + 2, 1, 1, 2, Ink.gray[5])
        ..rect(x + 1, 4, 1, 2, Ink.gray[5]);
    }
    d.body
      // A crumpet on a stick for a sceptre.
      ..rect(20, 17, 1, 12, Ink.gold[2])
      ..ball(18, 11 + d.sway, 5, 5, Tones.lightWood)
      ..px(20, 13 + d.sway, Ink.wood[3]);
    d.glow = Ink.red[1];
  },
  'hollis_of_the_hedge': (d) {
    for (final (i, x) in [5, 8, 14, 17].indexed) {
      final lift = d.walking && (i + d.frame).isEven ? 1 : 0;
      d.feet
        ..rect(x, 22, 2, 9 - lift, Ink.leaf[i.isEven ? 1 : 2])
        ..rect(x, 29 - lift, 2, 2, Ink.wood[1]);
    }
    d.body
      ..form(Tones.darkLeaf, (m) {
        m
          ..oval(3, 16, 17, 9, 1)
          ..poly([(13, 19), (14, 10), (19, 10), (19, 21)], 1)
          ..oval(12, 8, 10, 7, 1);
      }, shade: 2)
      ..dots([(6, 18), (9, 20), (12, 18), (15, 21), (5, 21)], Ink.leaf[4])
      ..rect(21, 11, 2, 2, Ink.outline)
      ..path([(14, 8), (12, 5), (7, 5), (6, 2)], Ink.wood[4])
      ..path([(10, 5), (10, 2)], Ink.wood[4])
      ..path([(17, 8), (18, 5), (21, 4), (22, 2)], Ink.wood[4])
      ..path([(18, 5), (17, 2)], Ink.wood[4]);
    for (final (x, y) in [(5, 7 + d.sway), (9, 8), (20, 6 + d.sway)]) {
      d.body
        ..rect(x, y - 1, 3, 1, Ink.gold[1])
        ..rect(x, y, 3, 3, Ink.gold[4]);
    }
    d
      ..eyes(17, 17, 10, color: d.asleep ? Ink.outline : Ink.gold[4])
      ..glow = Ink.leaf[3];
  },
  'sybil_thunderhill': (d) {
    d.legs(6, 14, 27, Tones.stone, Tones.iron, width: 4);
    d.body
      ..form(tone(Ink.night, 5), (m) {
        m.poly([(5, 16), (19, 16), (22, 28), (2, 28)], 1);
      }, shade: 2)
      ..rect(4, 21, 16, 2, Ink.gold[2])
      ..box(1, 16, 5, 9, tone(Ink.gray, 4))
      ..box(18, 16, 5, 9, tone(Ink.gray, 4))
      ..form(Tones.iron, (m) {
        m
          ..oval(1, 5, 10, 10, 1)
          ..oval(5, 1, 14, 11, 1)
          ..oval(13, 5, 10, 10, 1)
          ..oval(1, 10, 6, 8, 1)
          ..oval(17, 10, 6, 8, 1);
      }, shade: 2)
      ..ball(6, 7, 12, 11, tone(Ink.gray, 4))
      ..rect(10, 15, 5, 1, Ink.outline);
    if (d.sway == 1) {
      d.body
        ..path([(4, 11), (2, 14), (4, 14), (2, 18)], Ink.gold[4])
        ..path([(20, 4), (22, 7), (20, 7), (21, 10)], Ink.gold[4]);
    }
    d
      ..eyes(10, 14, 11)
      ..blush(7, 15, 14)
      ..glow = Ink.night[6];
  },
  'cinder': (d) {
    final hop = d.walking ? d.beat : 0;
    d.feet
      ..form(Tones.brass, (m) => m.oval(3, 22, 19, 12, 1))
      ..dots([
        for (var i = 0; i < 9; i++) (5 + i * 2, 25 + (i * 5) % 5),
      ], Ink.rose[4])
      ..dots([
        for (var i = 0; i < 8; i++) (6 + i * 2, 24 + (i * 3) % 6),
      ], Ink.blue[4])
      ..dots([(10, 25), (15, 27), (8, 29)], Ink.mint[2]);
    d.feet.clear(0, 31, dollWidth, 1);
    d.body
      ..form(Tones.red, (m) {
        m
          ..path([(5, 23 - hop), (1, 21), (2, 16), (4, 15)], 1, thick: 3)
          ..oval(3, 16 - hop, 15, 10, 1)
          ..oval(10, 6 - hop, 12, 11, 1)
          ..rect(13, 14 - hop, 5, 6, 1);
      }, shade: 2)
      ..poly([(2, 16), (4, 11), (6, 15)], Ink.orange[2])
      ..poly([(12, 8 - hop), (10, 2 - hop), (15, 6 - hop)], Ink.gold[4])
      ..poly([(17, 7 - hop), (20, 2 - hop), (20, 8 - hop)], Ink.gold[4])
      ..shape([
        (9, 18 - hop),
        (3, 9 - hop - d.sway),
        (11, 13 - hop),
      ], Tones.orange)
      ..rect(18, 14 - hop, 4, 1, Ink.red[1])
      ..px(21, 11 - hop, Ink.outline);
    if (d.sway == 1) d.body.rect(22, 9 - hop, 1, 2, Ink.gray[5]);
    d
      ..bigEyes(13, 18, 10 - hop)
      ..glow = Ink.orange[1];
  },
  'the_moon_off_duty': (d) {
    d.legs(8, 14, 27, Tones.gold, Tones.blue);
    d.body
      ..form((light: Ink.gray[6], mid: Ink.gold[5], dark: Ink.gold[4]), (m) {
        m
          ..oval(2, 2, 22, 26, 1)
          ..oval(11, 1, 18, 21, 0);
      }, shade: 2)
      ..oval(4, 17, 3, 3, Ink.gold[4])
      ..oval(9, 23, 4, 3, Ink.gold[4])
      ..rect(8, 16, 3, 1, Ink.rose[4])
      ..rect(18, 23, 4, 1, Ink.gold[4])
      ..box(17, 24, 6, 5, Tones.wood)
      ..rect(19, 22, 2, 2, Ink.wood[4]);
    d
      ..eyes(6, 9, 11)
      ..glow = Ink.gold[4];
  },
  'elspeth': (d) {
    ghostBody(d, Tones.gold, top: 6);
    d.body
      ..form(Tones.cloth, (m) {
        m
          ..oval(4, 5, 16, 11, 1)
          ..oval(9, 2, 6, 6, 1)
          ..oval(8, 9, 9, 9, 0);
      })
      ..oval(7, 8, 10, 10, Ink.gold[5])
      ..poly([(5, 18), (19, 18), (16, 24), (12, 26), (8, 24)], Ink.gold[4])
      ..path([(9, 14), (11, 15), (14, 14)], Ink.gold[0]);
    // The keys.
    d.body.path([
      (16, 19),
      (20, 19),
      (22, 22),
      (20, 25),
      (16, 25),
      (14, 22),
      (16, 19),
    ], Ink.gray[6]);
    for (final (x, y) in [(15, 25), (18, 26 + d.sway), (21, 24)]) {
      d.body
        ..rect(x, y, 1, 4, Ink.gold[1])
        ..rect(x + 1, y + 3, 1, 1, Ink.gold[1]);
    }
    d
      ..eyes(10, 14, 11, color: Ink.gold[0])
      ..glow = Ink.gold[4];
  },
  'old_lull': (d) {
    d.floats = true;
    final flap = d.sway;
    d.body
      ..form(tone(Ink.blue, 1), (m) {
        m
          ..oval(5, 9, 18, 16, 1)
          ..poly([(8, 14), (2, 16), (3, 21), (9, 23)], 1)
          ..poly([(4, 18), (2, 10 + flap), (6, 13)], 1)
          ..poly([(4, 17), (1, 14 + flap), (2, 20)], 1);
      }, shade: 2)
      ..form(tone(Ink.blue, 4), (m) {
        m
          ..oval(9, 19, 13, 6, 1)
          ..rect(9, 17, 14, 3, 0);
      })
      ..shape([(12, 21), (8, 28 - flap), (15, 25)], tone(Ink.blue, 2))
      ..dots([(8, 13), (11, 11), (15, 13), (10, 17), (6, 17)], Ink.gold[4])
      ..dots([(13, 16), (17, 11), (20, 14)], Ink.gray[6])
      ..dots([(11, 10), (11, 12), (10, 11), (12, 11)], Ink.gold[3])
      ..path([(13, 8), (13, 5), (10, 3 + flap)], Ink.blue[4])
      ..path([(14, 8), (14, 5), (17, 3 + flap)], Ink.blue[4]);
    d
      ..eyes(18, 18, 16, color: Ink.gray[6])
      ..glow = Ink.blue[3];
  },
  'the_door_with_no_room': (d) {
    d.legs(5, 15, 27, Tones.gold, Tones.brass, width: 4);
    final light = d.sway == 0 ? Ink.gold[4] : Ink.gold[5];
    d.body
      ..form(Tones.brass, (m) {
        m
          ..oval(2, 1, 20, 18, 1)
          ..rect(2, 9, 20, 20, 1);
      })
      ..oval(4, 3, 16, 15, light)
      ..rect(4, 10, 16, 18, light)
      ..form(Tones.wine, (m) {
        m
          ..oval(5, 4, 14, 14, 1)
          ..rect(5, 10, 14, 17, 1);
      })
      ..box(7, 17, 4, 8, tone(Ink.rose, 2))
      ..box(13, 17, 4, 8, tone(Ink.rose, 2))
      ..rect(12, 5, 1, 21, Ink.rose[1])
      ..rect(17, 16, 1, 2, Ink.gold[3])
      ..dots([
        (3, 9),
        (20, 9),
        (3, 20),
        (20, 20),
        (11, 2),
        (12, 2),
      ], Ink.gold[5]);
    if (d.asleep) {
      d.body
        ..rect(7, 12, 4, 1, light)
        ..rect(13, 12, 4, 1, light);
    } else {
      d.body
        ..oval(7, 9, 4, 5, light)
        ..oval(14, 9, 4, 5, light)
        ..rect(9, 11, 1, 2, Ink.rose[0])
        ..rect(16, 11, 1, 2, Ink.rose[0]);
    }
    d.glow = Ink.gold[3];
  },
};
