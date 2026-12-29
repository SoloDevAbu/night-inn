import '../colors.dart';
import 'doll.dart';

/// Guests who only come during a seasonal event, in the order of the year.
final Map<String, DrawDoll> seasonalGuests = {
  // Secret Admirers.
  'rosalind_thorn': (d) {
    d.legs(9, 12, 26, Tones.leaf, Tones.darkLeaf, width: 2);
    d.body
      ..rect(11, 17, 2, 10, Ink.leaf[2])
      ..shape([(11, 23), (3, 21), (2, 17), (8, 18)], Tones.leaf)
      ..shape([(13, 23), (21, 21 - d.sway), (22, 17), (16, 18)], Tones.leaf)
      ..dots([(10, 19), (13, 21), (10, 25)], Ink.leaf[4])
      ..ball(3, 5, 9, 11, Tones.red)
      ..ball(12, 5, 9, 11, Tones.red)
      ..ball(7, 2, 10, 9, Tones.red)
      ..ball(6, 7, 12, 11, Tones.pink)
      ..path([(9, 6), (11, 4), (14, 4), (15, 6)], Ink.red[1]);
    d
      ..eyes(10, 14, 11)
      ..blush(8, 15, 14);
  },
  'arlo_arrow': (d) {
    d.floats = true;
    final flap = d.sway * 3;
    d.body
      ..shape([(8, 14), (2, 7 + flap), (2, 17), (5, 16), (8, 20)], Tones.grape)
      ..shape([
        (16, 14),
        (22, 7 + flap),
        (22, 17),
        (19, 16),
        (16, 20),
      ], Tones.grape)
      ..form(Tones.purple, (m) {
        m
          ..oval(6, 7, 12, 12, 1)
          ..poly([(6, 11), (6, 3), (11, 8)], 1)
          ..poly([(18, 11), (18, 3), (13, 8)], 1)
          ..oval(8, 16, 8, 9, 1);
      })
      ..poly([(7, 8), (7, 5), (9, 8)], Ink.rose[5])
      ..poly([(17, 8), (17, 5), (15, 8)], Ink.rose[5])
      ..rect(8, 21, 8, 4, Ink.gray[6])
      ..rect(8, 24, 8, 1, Ink.gray[4])
      // A bow, and an arrow that ends in a heart.
      ..path([(16, 15), (20, 19), (20, 23), (16, 27)], Ink.gold[2])
      ..line(16, 16, 16, 27, Ink.gray[5])
      ..line(9, 21, 20, 21, Ink.wood[4])
      ..rect(20, 20, 2, 3, Ink.red[2]);
    d
      ..eyes(9, 14, 11, color: Ink.gold[4])
      ..blush(8, 15, 14);
    d.body.dots([(11, 15), (13, 15)], Ink.gray[6]);
  },
  'the_unsigned_letter': (d) {
    d.floats = true;
    final flap = d.sway;
    d.body
      ..shape([(5, 17), (1, 12 + flap * 2), (2, 20)], Tones.pink)
      ..shape([(19, 17), (23, 12 + flap * 2), (22, 20)], Tones.pink)
      ..box(3, 9, 18, 16, Tones.bone, shade: 2)
      ..line(4, 10, 11, 17, Ink.wood[5])
      ..line(19, 10, 12, 17, Ink.wood[5])
      ..line(4, 23, 9, 18, Ink.wood[5])
      ..line(19, 23, 14, 18, Ink.wood[5])
      // The seal is a heart.
      ..oval(8, 14, 5, 5, Ink.red[2])
      ..oval(11, 14, 5, 5, Ink.red[2])
      ..poly([(8, 17), (16, 17), (12, 22)], Ink.red[2])
      ..px(10, 15, Ink.red[3])
      // Hearts that nobody has claimed.
      ..dots([
        (6, 5 - flap),
        (8, 5 - flap),
        (6, 6 - flap),
        (7, 6 - flap),
      ], Ink.rose[4])
      ..dots([(8, 6 - flap), (7, 7 - flap)], Ink.rose[4])
      ..dots([(16, 3 + flap), (18, 3 + flap), (16, 4 + flap)], Ink.rose[5])
      ..dots([(17, 4 + flap), (18, 4 + flap), (17, 5 + flap)], Ink.rose[5]);
    d
      ..eyes(7, 16, 12)
      ..glow = Ink.rose[4];
  },
  // Blossom Moon.
  'petal_pip': (d) {
    d.legs(8, 13, 27, Tones.leaf, Tones.leaf);
    d.body
      ..ball(5, 14, 14, 15, Tones.lime, shade: 2)
      ..rect(11, 9, 2, 6, Ink.leaf[2])
      ..shape([(12, 13), (18, 12), (20, 8), (14, 9)], Tones.leaf);
    for (final (x, y) in [(8, 1), (13, 3), (12, 8), (6, 8), (4, 4)]) {
      d.body.ball(x, y + d.sway, 6, 5, Tones.pink);
    }
    d.body
      ..rect(10, 5 + d.sway, 4, 4, Ink.gold[3])
      ..rect(11, 5 + d.sway, 2, 2, Ink.gold[4]);
    d
      ..bigEyes(8, 14, 18)
      ..blush(7, 16, 22);
    d.body.rect(11, 23, 2, 1, Ink.leaf[1]);
  },
  'late_hatch': (d) {
    d.legs(8, 13, 26, Tones.orange, Tones.orange, width: 2);
    d.body
      ..ball(5, 5, 14, 15, Tones.gold)
      ..poly([(11, 6), (10, 2), (12, 4), (14, 1), (14, 6)], Ink.gold[3])
      ..form(Tones.sky, (m) {
        m
          ..oval(3, 12, 18, 16, 1)
          ..rect(3, 9, 18, 8, 0);
        for (var x = 3; x < 19; x += 4) {
          m.poly([(x, 18), (x + 2, 13), (x + 5, 18)], 1);
        }
      }, shade: 2)
      ..rect(5, 21, 14, 2, Ink.rose[5])
      ..dots([(7, 25), (11, 25), (15, 25), (9, 19), (13, 19)], Ink.gray[6])
      ..poly([(10, 11), (14, 11), (12, 14)], Ink.orange[2]);
    d
      ..eyes(8, 15, 9)
      ..blush(6, 16, 12);
  },
  'grandma_bough': (d) {
    final lean = d.sway;
    d.legs(7, 13, 26, Tones.darkWood, Tones.darkWood, width: 4);
    d.body
      ..form(Tones.wood, (m) {
        m
          ..poly([(8, 11), (16, 11), (17, 20), (20, 29), (4, 29), (7, 20)], 1)
          ..path([(8, 19), (3, 17), (2, 13)], 1, thick: 2)
          ..path([(16, 19), (20, 17), (21, 13)], 1, thick: 2);
      }, shade: 2)
      ..form(Tones.pink, (m) {
        m
          ..oval(1, 5, 11, 9, 1)
          ..oval(12, 5, 11, 9, 1)
          ..oval(5, 1, 14, 11, 1);
      }, shade: 2)
      ..dots([(5, 8), (9, 4), (14, 6), (18, 9), (12, 9), (7, 11)], Ink.rose[6])
      ..dots([(10, 7), (16, 4), (20, 7), (3, 10)], Ink.rose[4])
      ..dots([
        (2, 18 + lean * 2),
        (21, 22 + lean * 2),
        (3, 25 - lean),
        (20, 28 - lean),
      ], Ink.rose[5])
      // Small round glasses.
      ..rect(8, 15, 3, 3, Ink.gold[5])
      ..rect(13, 15, 3, 3, Ink.gold[5])
      ..rect(11, 16, 2, 1, Ink.gold[3])
      ..path([(10, 21), (12, 22), (14, 21)], Ink.wood[1]);
    d
      ..eyes(9, 14, 16)
      ..glow = Ink.rose[4];
  },
  // Firefly Nights.
  'blink_bixby': (d) {
    d.floats = true;
    final flap = d.beat;
    final light = d.sway == 0 ? Ink.gold[4] : Ink.leaf[5];
    d.body
      ..shape([(10, 14), (3, 6 + flap), (2, 12 + flap), (8, 18)], Tones.sky)
      ..shape([(14, 14), (21, 6 + flap), (22, 12 + flap), (16, 18)], Tones.sky)
      ..ball(7, 18, 10, 11, Tones.gold)
      ..oval(8, 20, 8, 8, light)
      ..box(8, 13, 8, 7, Tones.red)
      ..ball(6, 5, 12, 10, Tones.black)
      ..path([(9, 6), (7, 2), (5, 2)], Ink.night[5])
      ..path([(15, 6), (17, 2), (19, 2)], Ink.night[5])
      ..rect(8, 23, 8, 1, Ink.gold[2]);
    d
      ..bigEyes(9, 14, 8, color: Ink.gold[5])
      ..blush(8, 15, 12);
  },
  'sidney_shade': (d) {
    ghostBody(d, Tones.pink, top: 6);
    d.body
      // Where the sunglasses were yesterday.
      ..rect(7, 11, 11, 4, Ink.gray[6])
      ..form(Tones.gold, (m) {
        m
          ..oval(1, 5, 22, 5, 1)
          ..oval(6, 1, 12, 8, 1);
      })
      ..rect(6, 6, 12, 1, Ink.blue[3])
      // An ice lolly for the way.
      ..box(17, 16, 4, 7, Tones.mint)
      ..rect(18, 23, 2, 4, Ink.wood[5])
      ..px(18, 24 + d.sway, Ink.mint[2]);
    d.eyes(9, 14, 12);
    d.body.path([(10, 18), (12, 19), (14, 18)], Ink.rose[3]);
  },
  'the_longest_day': (d) {
    d.legs(8, 13, 26, Tones.orange, Tones.navy);
    final spin = d.beat;
    for (final (x, y) in [
      (11, 1), (18, 4), (20, 11), (18, 18), (4, 18), (2, 11), (4, 4), //
    ]) {
      d.body.rect(
        x + (y == 1 ? spin : 0),
        y + (x < 6 ? spin : 0),
        2,
        3,
        Ink.orange[2],
      );
    }
    d.body
      ..ball(4, 5, 16, 16, Tones.gold, shade: 2)
      ..form(
        Tones.blue,
        (m) => m.poly([(7, 20), (17, 20), (18, 27), (6, 27)], 1),
      )
      ..dots([(9, 23), (13, 22), (15, 25), (10, 26)], Ink.gray[6]);
    if (d.asleep) {
      // Lifts the sunglasses, but is still too bright to sleep well.
      d.body.rect(7, 6, 10, 2, Ink.outline);
      d.eyes(9, 14, 11);
    } else {
      d.body
        ..rect(5, 10, 14, 1, Ink.outline)
        ..rect(6, 11, 5, 3, Ink.outline)
        ..rect(13, 11, 5, 3, Ink.outline)
        ..px(7, 11, Ink.blue[3])
        ..px(14, 11, Ink.blue[3]);
    }
    d.body.path([(9, 16), (11, 18), (14, 17)], Ink.orange[0]);
    d
      ..blush(6, 16, 15)
      ..glow = Ink.orange[3];
  },
  // Falling Star Week.
  'wishbert': (d) {
    d.legs(8, 13, 25, Tones.gold, Tones.red, width: 2);
    d.body
      ..form(Tones.gold, (m) {
        m
          ..poly([(12, 2), (16, 10), (12, 22), (8, 10)], 1)
          ..poly([(1, 10), (23, 10), (16, 18), (8, 18)], 1)
          ..poly([(8, 14), (16, 14), (19, 26), (12, 21), (5, 26)], 1);
      }, shade: 2)
      // A plaster from the landing.
      ..rect(14, 7, 4, 2, Ink.skin[3])
      ..px(15, 7, Ink.skin[1]);
    d
      ..bigEyes(8, 14, 12)
      ..blush(7, 15, 16);
    d.body.rect(11, 17, 2, 1, Ink.gold[0]);
  },
  'stella_scope': (d) {
    d.legs(8, 13, 27, Tones.black, Tones.wine);
    gown(d, 14, 28, Tones.navy);
    arms(d, 5, 16, 16, Tones.navy, Tones.brass);
    d.body
      ..dots([(9, 20), (13, 18), (11, 24), (15, 25), (7, 26)], Ink.gold[4])
      // Her head is a telescope that always looks up a little.
      ..form(Tones.brass, (m) {
        m
          ..line(5, 11, 13, 7, 1, thick: 5)
          ..line(13, 5, 17, 3, 1, thick: 6);
      })
      ..rect(4, 11, 2, 5, Ink.wood[2])
      ..line(20, 3, 21, 8, Ink.blue[4])
      ..rect(11, 12, 2, 3, Ink.gold[1])
      ..path([(12, 7), (13, 12)], Ink.gold[4]);
    d.eyes(8, 11, 10);
    d.body.px(19, 5 + d.sway, Ink.gray[6]);
  },
  'halley_detour': (d) {
    d.floats = true;
    final flick = d.sway;
    d.body
      ..form(Tones.blue, (m) {
        m
          ..poly([(12, 6), (2, 2 + flick), (6, 10)], 1)
          ..poly([(9, 9), (1, 11 - flick), (7, 17)], 1)
          ..poly([(9, 16), (2, 22 - flick), (12, 22)], 1);
      }, shade: 2)
      ..poly([(12, 8), (5, 6 + flick), (8, 13)], Ink.blue[5])
      ..poly([(10, 14), (4, 17 - flick), (12, 20)], Ink.blue[5])
      ..ball(8, 6, 15, 16, Tones.sky, shade: 2)
      ..dots([(12, 8), (19, 17), (11, 18)], Ink.blue[3])
      // A map, held upside down.
      ..box(9, 21, 12, 7, Tones.bone)
      ..path([(11, 26), (13, 23), (16, 25), (18, 22)], Ink.red[2])
      ..rect(15, 22, 1, 5, Ink.wood[5]);
    d
      ..bigEyes(13, 18, 11)
      ..glow = Ink.blue[3];
    d.body.rect(16, 16, 2, 2, Ink.blue[1]);
  },
  // Pumpkin Parade.
  'candy_cornelia': (d) {
    ghostBody(d, Tones.orange);
    d.body
      ..rect(5, 8, 14, 3, Ink.gray[6])
      ..oval(7, 5, 10, 5, Ink.gray[6])
      ..rect(4, 19, 16, 4, Ink.gold[3])
      ..rect(19, 19, 1, 4, Ink.gold[2])
      // The bucket is never full enough.
      ..path([(14, 21), (15, 18), (19, 18), (20, 21)], Ink.gray[4])
      ..box(14, 21, 7, 7, Tones.purple)
      ..rect(15, 20, 2, 2, Ink.red[2])
      ..rect(18, 20 - d.sway, 2, 2, Ink.mint[2]);
    d
      ..bigEyes(8, 14, 12)
      ..blush(6, 16, 16);
    d.body.rect(11, 17, 2, 1, Ink.orange[0]);
  },
  'mr_strawbridge': (d) {
    d.legs(8, 13, 25, Tones.navy, Tones.gold);
    d.body
      // Arms out, as always.
      ..box(2, 16, 20, 4, Tones.leaf)
      ..box(7, 16, 10, 11, Tones.leaf)
      ..rect(1, 17, 2, 3 + d.sway, Ink.gold[3])
      ..rect(21, 17, 2, 4 - d.sway, Ink.gold[3])
      ..rect(9, 22, 3, 3, Ink.red[2])
      ..rect(13, 19, 2, 2, Ink.blue[3])
      ..ball(6, 6, 12, 11, Tones.lightWood)
      ..rect(4, 14, 3, 2, Ink.gold[3])
      ..rect(17, 14, 3, 2, Ink.gold[3])
      ..form(Tones.darkWood, (m) {
        m
          ..oval(2, 5, 20, 4, 1)
          ..poly([(6, 7), (10, 1), (15, 2), (18, 7)], 1);
      })
      ..rect(6, 6, 12, 1, Ink.orange[2])
      ..path([(9, 14), (12, 15), (15, 14)], Ink.wood[1])
      ..dots([(10, 13), (12, 14), (14, 13)], Ink.wood[1])
      ..poly([(11, 11), (13, 11), (12, 14)], Ink.orange[2]);
    d.eyes(9, 14, 10);
  },
  'drum_major_hollow': (d) {
    d.legs(8, 13, 26, Tones.cloth, Tones.black, shoeHeight: 3);
    d.body
      ..box(7, 16, 10, 11, Tones.red, shade: 2)
      ..rect(11, 16, 2, 11, Ink.gold[3])
      ..rect(5, 16, 3, 2, Ink.gold[3])
      ..rect(16, 16, 3, 2, Ink.gold[3])
      ..box(4, 17, 3, 6, Tones.red)
      ..box(17, 17, 3, 6, Tones.red);
    // The baton goes up and down with the beat.
    d.body
      ..line(20, 12 + d.sway * 2, 20, 26 + d.sway, Ink.gold[3])
      ..ball(18, 9 + d.sway * 2, 5, 5, Tones.gold)
      ..form(Tones.orange, (m) {
        m
          ..oval(3, 6, 10, 11, 1)
          ..oval(11, 6, 10, 11, 1)
          ..oval(7, 5, 10, 12, 1);
      }, shade: 2)
      ..box(8, 1, 8, 6, Tones.purple)
      ..rect(8, 6, 8, 1, Ink.gold[3])
      ..rect(11, 2, 2, 3, Ink.gold[4]);
    final light = d.beat == 0 ? Ink.gold[4] : Ink.gold[5];
    if (d.asleep) {
      d.body
        ..rect(6, 11, 4, 1, light)
        ..rect(14, 11, 4, 1, light);
    } else {
      d.body
        ..poly([(6, 12), (8, 8), (10, 12)], light)
        ..poly([(14, 12), (16, 8), (18, 12)], light);
    }
    d.body
      ..rect(7, 14, 10, 1, light)
      ..rect(9, 15, 2, 1, light)
      ..rect(13, 15, 2, 1, light);
    d.glow = Ink.orange[1];
  },
  // Long Night Fair.
  'flurry': (d) {
    ghostBody(d, Tones.sky, top: 7);
    d.body
      ..form(Tones.red, (m) {
        m
          ..oval(5, 3, 14, 10, 1)
          ..rect(4, 9, 16, 9, 0);
      })
      ..box(4, 8, 16, 3, Tones.cloth)
      ..ball(9, 1, 6, 5, Tones.cloth)
      ..box(4, 18, 16, 3, Tones.red)
      ..box(14, 20, 3, 6 + d.sway, Tones.red)
      ..dots([(6, 23), (9, 25), (18, 24), (11, 22)], Ink.gray[6]);
    d
      ..eyes(9, 14, 13)
      ..blush(7, 15, 16);
  },
  'tinsel_tom': (d) {
    for (final (i, x) in [6, 9, 14, 17].indexed) {
      final lift = d.walking && (i + d.frame).isEven ? 1 : 0;
      d.feet.rect(x, 24, 2, 7 - lift, Ink.night[i.isEven ? 3 : 4]);
    }
    d.body
      ..form(Tones.night, (m) {
        m
          ..oval(4, 15, 15, 11, 1)
          ..path([(5, 19), (2, 14), (3, 9 - d.sway)], 1, thick: 2)
          ..oval(9, 6, 13, 11, 1)
          ..poly([(10, 10), (10, 3), (15, 8)], 1)
          ..poly([(21, 10), (21, 3), (16, 8)], 1);
      }, shade: 2)
      // Wound up in what used to be on the tree.
      ..path([(5, 17), (9, 21), (14, 18), (18, 22)], Ink.gold[3], thick: 2)
      ..path([(5, 23), (9, 25), (14, 24)], Ink.gold[4])
      ..path([(10, 6), (15, 5), (20, 6)], Ink.gold[3])
      ..ball(6 + d.sway, 22, 5, 5, Tones.red)
      ..ball(15, 21, 5, 5, Tones.mint)
      ..rect(15, 13, 2, 1, Ink.rose[5]);
    d.bigEyes(12, 18, 9, color: d.asleep ? Ink.outline : Ink.gold[4]);
    if (!d.asleep) {
      d.body
        ..rect(13, 10, 1, 2, Ink.outline)
        ..rect(18, 10, 1, 2, Ink.outline);
    }
  },
  'the_old_year': (d) {
    d.legs(8, 13, 27, Tones.iron, Tones.black);
    gown(d, 14, 28, Tones.grape, flare: 3);
    arms(d, 4, 17, 16, Tones.grape, Tones.skin, length: 7);
    d.body
      ..rect(4, 27, 16, 1, Ink.gold[3])
      ..ball(6, 6, 12, 11, Tones.skin)
      ..form(Tones.cloth, (m) {
        m
          ..poly([(6, 13), (18, 13), (16, 21), (12, 26), (8, 21)], 1)
          ..rect(9, 12, 6, 1, 1);
      })
      ..rect(11, 15, 2, 1, Ink.rose[3])
      // The hat of last night's party.
      ..shape([(7, 8), (12, 0), (17, 8)], Tones.blue)
      ..rect(10, 5, 4, 1, Ink.gold[4])
      ..rect(8, 7, 8, 1, Ink.gold[4])
      // One of twelve suitcases.
      ..rect(18, 22, 3, 1, Ink.wood[1])
      ..box(16, 23, 7, 6, Tones.wood)
      ..rect(18, 25, 3, 2, Ink.gold[d.sway == 0 ? 3 : 4]);
    d
      ..eyes(9, 14, 9)
      ..glow = Ink.purple[2];
  },
};
