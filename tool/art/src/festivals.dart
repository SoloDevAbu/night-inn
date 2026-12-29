import 'dart:math' as math;

import 'art.dart';
import 'colors.dart';
import 'sheet.dart';

/// How a festival dresses up the inn. The file assets/content/events/events.json
/// says when each is on.
class _Look {
  const new({
    required this.cord,
    required this.hang,
    required this.shine,
    required this.yard,
    this.drift,
    this.ground,
  });

  /// The color of the garland's string.
  final int cord;

  /// Draws what hangs from the garland, with (x, y) as its top middle. Given
  /// its number, so that neighbors can differ.
  final void Function(Art a, int x, int y, int i) hang;

  /// Draws the parts of it that shine in the dark.
  final void Function(Art a, int x, int y, int i) shine;

  /// What stands beside the inn, on the left and on the right.
  final List<Art Function()> yard;

  /// What the air is full of, in all the ways it turns.
  final List<List<String>>? drift;

  /// What lies on the grass. It repeats sideways.
  final Art Function()? ground;
}

/// Sprites for every festival, named after its id.
List<Sprite> festivalSprites() => [
  for (final MapEntry(key: id, value: look) in _looks.entries) ...[
    Sprite.still('${id}_garland', _garland(look, look.hang, look.cord)),
    Sprite.still('${id}_garland_lights', _garland(look, look.shine)),
    for (final (i, draw) in look.yard.indexed)
      Sprite.still('${id}_yard_${i == 0 ? 'left' : 'right'}', draw()),
    if (look.drift case final drift?)
      Sprite('${id}_drift', [
        for (final rows in drift)
          Art(_driftSize, _driftSize)..rows(0, 0, rows, _driftColors),
      ], frameMs: 300),
    if (look.ground case final ground?) Sprite.still('${id}_ground', ground()),
  ],
];

const _driftSize = 5;

final Map<String, int> _driftColors = {
  'w': Ink.gray[6],
  's': Ink.blue[5],
  'p': Ink.rose[5],
  'q': Ink.rose[6],
  'r': Ink.red[2],
  't': Ink.red[3],
  'o': Ink.orange[2],
  'd': Ink.orange[1],
};

/// As wide as a room. The string hangs in four bows.
Art _garland(
  _Look look,
  void Function(Art a, int x, int y, int i) hang, [
  int? cord,
]) {
  const width = 160;
  const bow = 40;
  int sag(int x) => 1 + (5 * math.sin(math.pi * (x % bow) / bow)).round();
  final a = Art(width, 20);
  if (cord != null) {
    for (var x = 0; x < width; x++) {
      a.px(x, sag(x), cord);
    }
    for (var x = 0; x < width; x += bow) {
      a.rect(math.max(0, x - 1), 0, 2, 3, cord);
    }
  }
  for (var i = 0; i < 12; i++) {
    final x = i ~/ 3 * bow + 9 + i % 3 * 11;
    hang(a, x, sag(x) + 1, i);
  }
  return a;
}

void _heart(Art a, int x, int y, Tone tone) => a.form(tone, (m) {
  m
    ..rect(x - 3, y + 1, 3, 2, 1)
    ..rect(x + 1, y + 1, 3, 2, 1)
    ..rect(x - 2, y, 1, 1, 1)
    ..rect(x + 2, y, 1, 1, 1)
    ..rect(x - 3, y + 2, 7, 1, 1)
    ..rect(x - 2, y + 3, 5, 1, 1)
    ..rect(x - 1, y + 4, 3, 1, 1)
    ..px(x, y + 5, 1);
});

void _star(Art a, int x, int y, Tone tone) => a.form(tone, (m) {
  m
    ..rect(x, y, 1, 7, 1)
    ..rect(x - 1, y + 2, 3, 3, 1)
    ..rect(x - 3, y + 2, 7, 1, 1)
    ..dots([(x - 2, y + 5), (x + 2, y + 5), (x - 2, y + 6), (x + 2, y + 6)], 1);
});

void _pumpkin(Art a, int x, int y, int w, int h) => a
  ..form(Tones.orange, (m) {
    m
      ..oval(x, y, w * 3 ~/ 5, h, 1)
      ..oval(x + w * 2 ~/ 5, y, w - w * 2 ~/ 5, h, 1)
      ..oval(x + w ~/ 4, y - 1, w ~/ 2, h + 1, 1);
  }, shade: 2)
  ..rect(x + w ~/ 2 - 1, y - 3, 2, 3, Ink.leaf[3]);

/// Sprinkles what lies about. The same every time.
Art _litter(List<int> colors, int count) {
  final a = Art(64, 6);
  final random = math.Random(5);
  for (var i = 0; i < count; i++) {
    final x = random.nextInt(63);
    final color = colors[i % colors.length];
    a.rect(x, 1 + random.nextInt(4), 1 + i % 2, 1, color);
  }
  return a;
}

const List<Tone> _bulbs = [
  (light: 0xFFF07A58, mid: 0xFFD2443F, dark: 0xFF96283A),
  (light: 0xFFFFE59A, mid: 0xFFFFC857, dark: 0xFFD9923B),
  (light: 0xFFB9F0CB, mid: 0xFF7FD1A0, dark: 0xFF4A9470),
  (light: 0xFF9CCBF5, mid: 0xFF5F9BE0, dark: 0xFF3F66B0),
];

final Map<String, _Look> _looks = {
  'secret_admirers': _Look(
    cord: Ink.rose[2],
    hang: (a, x, y, i) => _heart(a, x, y, i.isEven ? Tones.red : Tones.pink),
    shine: (a, x, y, i) {
      if (i.isEven) a.rect(x - 2, y + 1, 2, 1, Ink.red[3]);
    },
    yard: [
      // A letter box that has never been this full.
      () {
        final a = Art(28, 40)
          ..box(12, 20, 4, 20, Tones.darkWood)
          ..form(Tones.red, (m) {
            m
              ..oval(4, 6, 20, 16, 1)
              ..rect(4, 13, 20, 10, 1);
          }, shade: 2)
          ..rect(7, 14, 14, 2, Ink.outline)
          ..box(8, 9, 9, 6, Tones.bone)
          ..rect(12, 11, 2, 2, Ink.red[2])
          ..box(14, 34, 11, 6, Tones.pink)
          ..rect(19, 36, 2, 2, Ink.red[2])
          ..box(3, 35, 9, 5, Tones.bone);
        _heart(a, 14, 0, Tones.red);
        return a..outline(Ink.outline);
      },
      () {
        final a = Art(28, 34)
          ..box(6, 24, 16, 10, Tones.darkWood)
          ..path([(14, 24), (14, 12)], Ink.leaf[3], thick: 2)
          ..path([(10, 24), (7, 15)], Ink.leaf[3])
          ..path([(18, 24), (21, 15)], Ink.leaf[3])
          ..ball(9, 2, 10, 10, Tones.red)
          ..ball(2, 9, 8, 8, Tones.pink)
          ..ball(18, 9, 8, 8, Tones.pink)
          ..dots([(13, 5), (14, 7), (12, 7)], Ink.red[0])
          ..dots([(5, 12), (21, 12)], Ink.rose[3]);
        _heart(a, 14, 26, Tones.red);
        return a..outline(Ink.outline);
      },
    ],
    drift: const [
      ['.r.r.', 'rtrrr', 'rrrrr', '.rrr.', '..r..'],
      ['.p.p.', 'pqppp', 'ppppp', '.ppp.', '..p..'],
    ],
  ),
  'blossom_moon': _Look(
    cord: Ink.wood[4],
    hang: (a, x, y, i) {
      if (i % 3 == 1) {
        a
          ..ball(x - 4, y + 1, 9, 9, Tones.bone)
          ..rect(x - 2, y, 5, 1, Ink.wood[2])
          ..rect(x - 2, y + 10, 5, 1, Ink.wood[2])
          ..rect(x, y + 11, 1, 3, Ink.rose[4]);
        return;
      }
      a
        ..rect(x - 2, y + 1, 5, 3, Ink.rose[5])
        ..rect(x - 1, y, 3, 5, Ink.rose[5])
        ..px(x, y + 2, Ink.gold[3])
        ..px(x - 1, y + 1, Ink.rose[6]);
    },
    shine: (a, x, y, i) {
      if (i % 3 == 1) a.oval(x - 2, y + 2, 5, 7, Ink.gold[4]);
    },
    yard: [
      // Someone hid them where even they won't find them.
      () => Art(30, 20)
        ..ball(2, 6, 10, 13, Tones.sky)
        ..rect(3, 11, 8, 2, Ink.gold[4])
        ..ball(17, 4, 11, 15, Tones.pink)
        ..dots([(20, 8), (24, 10), (21, 13), (25, 14)], Ink.rose[6])
        ..ball(10, 9, 9, 11, Tones.mint)
        ..path([(11, 14), (13, 12), (15, 14), (17, 12)], Ink.gold[4])
        ..outline(Ink.outline),
      () {
        final a = Art(40, 48)
          ..form(Tones.wood, (m) {
            m
              ..path([(20, 47), (19, 34), (23, 24)], 1, thick: 4)
              ..path([(20, 34), (11, 24)], 1, thick: 3);
          });
        for (final (x, y, w, h) in [
          (2, 12, 20, 16), (18, 10, 20, 17), (9, 1, 22, 18), //
        ]) {
          a.ball(x, y, w, h, Tones.pink, shade: 2);
        }
        return a
          ..dots([
            (8, 17), (14, 9), (20, 5), (26, 15), (31, 18), (17, 18), (24, 9),
            (12, 23), (30, 23), //
          ], Ink.rose[6])
          ..outline(Ink.outline);
      },
    ],
    drift: const [
      ['.....', '.pq..', '.ppp.', '..p..', '.....'],
      ['.....', '..q..', '.pp..', '.p...', '.....'],
      ['.....', '.....', '.qpp.', '.....', '.....'],
    ],
    ground: () => _litter([Ink.rose[5], Ink.rose[6], Ink.rose[4]], 26),
  ),
  'firefly_nights': _Look(
    cord: Ink.leaf[3],
    hang: (a, x, y, i) => a
      ..rect(x - 1, y, 3, 2, Ink.wood[4])
      ..box(x - 3, y + 2, 7, 8, Tones.navy)
      ..rect(x - 2, y + 3, 5, 6, Ink.blue[0])
      ..px(x - 2, y + 3, Ink.blue[4])
      ..px(x - 1 + i % 3, y + 5 + i % 2, Ink.leaf[5]),
    shine: (a, x, y, i) => a
      ..rect(x - 1 + i % 3, y + 5 + i % 2, 2, 2, Ink.gold[4])
      ..px(x - 1 + (i + 1) % 3, y + 8 - i % 2, Ink.leaf[5]),
    yard: [
      () {
        final a = Art(26, 46);
        for (final (x, top) in [(5, 14), (13, 4), (20, 18)]) {
          a.line(x, 46, x, top + 8, Ink.leaf[3], thick: 2);
        }
        a
          ..form(Tones.lime, (m) {
            m
              ..poly([(5, 44), (0, 32), (6, 38)], 1)
              ..poly([(14, 44), (23, 30), (16, 34)], 1);
          })
          ..ball(0, 10, 11, 11, Tones.gold)
          ..ball(7, 0, 13, 13, Tones.gold)
          ..ball(15, 14, 11, 11, Tones.gold)
          ..ball(3, 13, 5, 5, Tones.darkWood)
          ..ball(11, 4, 5, 5, Tones.darkWood)
          ..ball(18, 17, 5, 5, Tones.darkWood);
        return a..outline(Ink.outline);
      },
      () => Art(36, 26)
        ..shape([(2, 25), (18, 2), (34, 25)], Tones.orange, shade: 2)
        ..poly([(12, 25), (18, 8), (24, 25)], Ink.night[1])
        ..rect(17, 0, 2, 4, Ink.wood[4])
        ..line(18, 4, 7, 21, Ink.gold[4])
        ..line(18, 4, 29, 21, Ink.gold[4])
        ..outline(Ink.outline),
    ],
  ),
  'falling_stars': _Look(
    cord: Ink.night[6],
    hang: (a, x, y, i) {
      if (i % 3 == 1) {
        a.form(Tones.gold, (m) {
          m
            ..oval(x - 4, y + 1, 9, 10, 1)
            ..oval(x - 1, y, 7, 8, 0);
        });
        return;
      }
      a.rect(x, y, 1, 1 + i % 3, Ink.night[6]);
      _star(a, x, y + 1 + i % 3, Tones.gold);
    },
    shine: (a, x, y, i) {
      if (i % 3 == 1) {
        a.rect(x - 4, y + 5, 2, 3, Ink.gold[4]);
      } else {
        a.rect(x - 1, y + 3 + i % 3, 3, 2, Ink.gold[4]);
      }
    },
    yard: [
      // One star came down, and now it does not want to leave.
      () {
        final a = Art(30, 24)
          ..form(Tones.darkWood, (m) => m.oval(1, 17, 28, 12, 1))
          ..form(Tones.gold, (m) {
            m
              ..poly([(15, 0), (20, 20), (10, 20)], 1)
              ..poly([(3, 8), (27, 8), (17, 17), (13, 17)], 1)
              ..poly([(9, 12), (21, 12), (25, 23), (5, 23)], 1);
          }, shade: 2)
          ..rect(12, 11, 2, 3, Ink.outline)
          ..rect(17, 11, 2, 3, Ink.outline)
          ..rect(14, 15, 3, 1, Ink.outline)
          ..rect(4, 21, 22, 3, Ink.wood[2]);
        return a..outline(Ink.outline);
      },
      () => Art(34, 40)
        ..line(16, 22, 6, 39, Ink.wood[3], thick: 2)
        ..line(17, 22, 27, 39, Ink.wood[3], thick: 2)
        ..line(17, 22, 17, 38, Ink.wood[2], thick: 2)
        ..form(Tones.brass, (m) {
          m.poly([(5, 21), (26, 3), (31, 9), (9, 26)], 1);
        }, shade: 2)
        ..line(24, 4, 30, 11, Ink.gold[4], thick: 2)
        ..rect(3, 22, 4, 4, Ink.night[4])
        ..outline(Ink.outline),
    ],
  ),
  'pumpkin_parade': _Look(
    cord: Ink.night[4],
    hang: (a, x, y, i) {
      if (i.isOdd) {
        a.rows(
          x - 6,
          y + 1,
          const [
            '.....b.b.....',
            '.bb..bbb..bb.',
            'bbbbbebebbbbb',
            'b.bbbbbbbbb.b',
            '....b.b.b....',
          ],
          {'b': Ink.purple[2], 'e': Ink.gold[4]},
        );
        return;
      }
      _pumpkin(a, x - 4, y + 3, 9, 8);
    },
    shine: (a, x, y, i) {
      if (i.isOdd) return;
      a
        ..rect(x - 2, y + 5, 2, 2, Ink.gold[4])
        ..rect(x + 1, y + 5, 2, 2, Ink.gold[4])
        ..rect(x - 2, y + 8, 5, 1, Ink.gold[3]);
    },
    yard: [
      () {
        final a = Art(34, 30);
        _pumpkin(a, 2, 13, 20, 16);
        _pumpkin(a, 19, 19, 13, 10);
        return a
          ..poly([(6, 21), (8, 17), (10, 21)], Ink.gold[4])
          ..poly([(13, 21), (15, 17), (17, 21)], Ink.gold[4])
          ..rect(7, 23, 10, 2, Ink.gold[4])
          ..rect(10, 23, 2, 1, Ink.orange[1])
          ..rect(23, 22, 2, 2, Ink.gold[4])
          ..rect(27, 22, 2, 2, Ink.gold[4])
          ..rect(24, 26, 4, 1, Ink.gold[4])
          ..outline(Ink.outline);
      },
      // A scarecrow whom the crows quite like.
      () {
        final a = Art(38, 48)
          ..box(17, 18, 3, 30, Tones.darkWood)
          ..box(3, 23, 31, 3, Tones.darkWood)
          ..form(Tones.grape, (m) {
            m
              ..rect(6, 21, 25, 6, 1)
              ..poly([(11, 21), (26, 21), (28, 39), (9, 39)], 1);
          }, shade: 2)
          ..rect(14, 29, 3, 3, Ink.orange[2])
          ..rect(21, 33, 3, 3, Ink.gold[3])
          ..rect(2, 23, 4, 3, Ink.gold[4])
          ..rect(32, 23, 4, 3, Ink.gold[4]);
        _pumpkin(a, 11, 8, 15, 13);
        return a
          ..form(Tones.black, (m) {
            m
              ..oval(8, 7, 21, 4, 1)
              ..poly([(13, 8), (17, 0), (21, 0), (24, 8)], 1);
          })
          ..rect(15, 13, 2, 2, Ink.gold[4])
          ..rect(20, 13, 2, 2, Ink.gold[4])
          ..rect(15, 17, 7, 1, Ink.gold[4])
          ..outline(Ink.outline);
      },
    ],
    drift: const [
      ['..o..', '.ooo.', 'oodoo', '.odo.', '..d..'],
      ['.....', '.oo..', '.odo.', '..do.', '.....'],
      ['.....', '..r..', '.rtr.', '..r..', '.....'],
    ],
    ground: () => _litter([Ink.orange[2], Ink.orange[1], Ink.red[2]], 30),
  ),
  'long_night_fair': _Look(
    cord: Ink.leaf[3],
    hang: (a, x, y, i) => a
      ..rect(x, y, 1, 1, Ink.gray[2])
      ..ball(x - 2, y + 1, 5, 6, _bulbs[i % 4])
      ..rect(x - 1, y, 3, 1, Ink.leaf[2]),
    shine: (a, x, y, i) => a
      ..oval(x - 2, y + 1, 5, 6, _bulbs[i % 4].mid)
      ..rect(x - 1, y + 2, 2, 2, _bulbs[i % 4].light),
    yard: [
      () => Art(26, 42)
        ..form(Tones.cloth, (m) {
          m
            ..oval(1, 23, 24, 22, 1)
            ..oval(4, 9, 18, 18, 1);
        }, shade: 2)
        ..rect(9, 15, 2, 3, Ink.outline)
        ..rect(15, 15, 2, 3, Ink.outline)
        ..rect(12, 18, 6, 2, Ink.orange[2])
        ..box(5, 23, 16, 3, Tones.red)
        ..box(17, 24, 3, 9, Tones.red)
        ..rect(11, 30, 2, 2, Ink.outline)
        ..rect(11, 35, 2, 2, Ink.outline)
        ..box(7, 1, 12, 9, Tones.black)
        ..box(4, 9, 18, 2, Tones.black)
        ..rect(7, 7, 12, 2, Ink.red[2])
        ..outline(Ink.outline),
      () {
        final a = Art(40, 56)
          ..box(17, 48, 6, 8, Tones.darkWood)
          ..form(Tones.leaf, (m) {
            m
              ..poly([(20, 5), (30, 21), (10, 21)], 1)
              ..poly([(20, 13), (34, 35), (6, 35)], 1)
              ..poly([(20, 25), (39, 50), (1, 50)], 1);
          }, shade: 2);
        for (final (i, (x, y)) in [
          (15, 17), (22, 18), (10, 30), (18, 28), (27, 31), (5, 45), (14, 41),
          (23, 44), (32, 45), //
        ].indexed) {
          a.ball(x, y, 4, 4, _bulbs[i % 4]);
        }
        _star(a, 20, 0, Tones.gold);
        return a..outline(Ink.outline);
      },
    ],
    drift: const [
      ['.....', '..w..', '.www.', '..w..', '.....'],
      ['.....', '..w..', '.....', '.....', '.....'],
      ['.....', '.....', '..ww.', '..ws.', '.....'],
    ],
    ground: () {
      final a = Art(64, 8)..rect(0, 2, 64, 3, Ink.gray[6]);
      for (var x = 0; x < 64; x += 8) {
        a
          ..rect(x, 1, 6, 1, Ink.gray[6])
          ..rect(x + 1, 5, 3 + x % 3, 1, Ink.blue[5])
          ..rect(x + 5, 5, 2, 2, Ink.gray[6]);
      }
      return a;
    },
  ),
};
