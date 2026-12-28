import 'package:night_inn/domain/inn/attack_rules.dart';

import 'art.dart';
import 'colors.dart';
import 'sheet.dart';

const _size = 48;

enum _Act { idle, move, attack }

/// Every monster, standing still, on the move and making a mess. They are
/// nuisances, not nightmares: big eyes, round shapes, no blood.
List<Sprite> monsterSprites() => [
  for (final kind in MonsterKind.values)
    for (final act in _Act.values)
      Sprite('${kind.name}_${act.name}', [
        for (var frame = 0; frame < 4; frame++) _draw(kind, act, frame),
      ], frameMs: act == _Act.idle ? 240 : 130),
];

Art _draw(MonsterKind kind, _Act act, int frame) {
  final a = Art(_size, _size);
  switch (kind) {
    case MonsterKind.scrollGoblin:
      _scrollGoblin(a, act, frame);
    case MonsterKind.pingImp:
      _pingImp(a, act, frame);
    case MonsterKind.glareMoth:
      _glareMoth(a, act, frame);
    case MonsterKind.doomWisp:
      _doomWisp(a, act, frame);
    case MonsterKind.tabHydra:
      _tabHydra(a, act, frame);
  }
  return a..outline(Ink.outline);
}

int _sway(int frame) => frame == 1 || frame == 2 ? 1 : 0;

/// How far into a strike a frame is: wind up, hit, hold, back.
int _strike(_Act act, int frame) =>
    act == _Act.attack ? const [-2, 5, 6, 1][frame] : 0;

/// A cross eye with a slanted brow.
void _eye(Art a, int x, int y, int color, {bool right = false}) {
  a
    ..oval(x, y, 7, 7, color)
    ..rect(x + 3, y + 2, 2, 4, Ink.outline)
    ..px(x + 3, y + 2, Ink.gray[6])
    ..line(
      x - 1,
      right ? y + 2 : y - 1,
      x + 6,
      right ? y - 1 : y + 2,
      Ink.outline,
      thick: 2,
    );
}

void _teeth(Art a, int x, int y, int count) {
  for (var i = 0; i < count; i++) {
    a.poly([
      (x + i * 4, y),
      (x + i * 4 + 4, y),
      (x + i * 4 + 2, y + 3),
    ], Ink.gray[6]);
  }
}

/// Feet that take turns.
void _feet(Art a, List<int> xs, int top, Tone tone, _Act act, int frame) {
  for (final (index, x) in xs.indexed) {
    final up = act == _Act.move && (index + frame).isEven ? 3 : 0;
    a
      ..rect(x + 1, top, 4, 44 - top - up, tone.mid)
      ..box(x, 43 - up, 8, 4, tone);
  }
}

/// A goblin who cannot put down an endless roll of paper.
void _scrollGoblin(Art a, _Act act, int frame) {
  final y = act == _Act.move ? -(frame % 2) * 2 : _sway(frame);
  final hit = _strike(act, frame);
  _feet(a, [13, 25], 36, Tones.lime, act, frame);
  a
    ..ball(10, 20 + y, 24, 21, Tones.lime, shade: 2)
    ..ball(15, 26 + y, 14, 13, tone(Ink.gold, 4))
    ..box(10, 34 + y, 24, 5, Tones.wood)
    ..form(Tones.lime, (m) {
      m
        ..oval(8, 5 + y, 28, 20, 1)
        ..poly([(11, 11 + y), (0, 5 + y), (9, 20 + y)], 1)
        ..poly([(33, 11 + y), (44, 5 + y), (35, 20 + y)], 1);
    }, shade: 2);
  _eye(a, 13, 10 + y, Ink.gold[4]);
  _eye(a, 25, 10 + y, Ink.gold[4], right: true);
  a.rect(14, 19 + y, 16, hit > 3 ? 5 : 2, Ink.outline);
  _teeth(a, 15, 19 + y, 3);
  // The roll and its long, trailing end.
  final x = 30 + hit ~/ 2;
  a
    ..form(Tones.bone, (m) {
      m
        ..rect(x + 2, 28 + y, 8, 16, 1)
        ..rect(x + 2 - _sway(frame), 41, 12, 5, 1);
    })
    ..box(x, 24 + y, 13, 6, Tones.bone)
    ..rect(x - 1, 25 + y, 2, 4, Ink.wood[3])
    ..rect(x + 12, 25 + y, 2, 4, Ink.wood[3]);
  for (var i = 0; i < 4; i++) {
    a.rect(x + 4, 31 + y + (i * 3 + frame) % 10, 4 + i % 2, 1, Ink.night[6]);
  }
  a
    ..box(6, 26 + y, 5, 9, Tones.lime)
    ..box(28 + hit ~/ 2, 25 + y, 6, 5, Tones.lime);
}

/// An imp with a bell for a body who wants attention right now.
void _pingImp(Art a, _Act act, int frame) {
  final hit = _strike(act, frame);
  final y = act == _Act.move ? const [0, -3, -5, -3][frame] : _sway(frame);
  final tilt = act == _Act.idle ? _sway(frame) : const [-2, 2, -2, 2][frame];
  _feet(a, [15, 25], 36, Tones.red, act, frame);
  // Wings and tail.
  a
    ..shape([
      (12, 24 + y),
      (1, 14 + y - tilt),
      (3, 28 + y),
      (12, 32 + y),
    ], Tones.red)
    ..shape([
      (36, 24 + y),
      (46, 14 + y + tilt),
      (45, 28 + y),
      (36, 32 + y),
    ], Tones.red)
    ..path([(13, 38 + y), (6, 41 + y), (4, 36 + y)], Ink.red[2], thick: 2)
    ..poly([(2, 36 + y), (5, 31 + y), (8, 36 + y)], Ink.red[2])
    ..form(Tones.gold, (m) {
      m
        ..oval(12, 9 + y, 24, 24, 1)
        ..poly([(12, 21 + y), (36, 21 + y), (40, 37 + y), (8, 37 + y)], 1);
    }, shade: 2)
    ..box(7, 35 + y, 34, 4, Tones.brass)
    ..ball(20 + tilt * 2, 37 + y, 8, 6, Tones.brass)
    ..shape([(14, 13 + y), (11, 2 + y), (21, 10 + y)], Tones.red)
    ..shape([(34, 13 + y), (37, 2 + y), (27, 10 + y)], Tones.red);
  _eye(a, 15, 15 + y, Ink.gray[6]);
  _eye(a, 26, 15 + y, Ink.gray[6], right: true);
  a
    ..oval(17, 25 + y, 14, hit > 3 ? 9 : 5, Ink.outline)
    ..rect(20, 25 + y, 2, 2, Ink.gray[6])
    ..rect(26, 25 + y, 2, 2, Ink.gray[6])
    // The red badge that never goes away.
    ..ball(31, 5 + y, 13, 12, Tones.red)
    ..rect(37, 8 + y, 2, 6, Ink.gray[6])
    ..rect(36, 9 + y, 1, 1, Ink.gray[6]);
  if (act == _Act.attack && frame > 0) {
    for (final (x, r) in [(4, 3), (1, 5)]) {
      a
        ..rect(x, 24 - r + y, 2, r * 2, Ink.gold[4])
        ..rect(46 - x, 24 - r + y, 2, r * 2, Ink.gold[4]);
    }
  }
}

/// A moth whose wings shine as bright as a screen in a dark room.
void _glareMoth(Art a, _Act act, int frame) {
  final flap = act == _Act.idle ? _sway(frame) * 3 : const [0, 5, 8, 5][frame];
  final y = const [0, -1, -2, -1][frame];
  final hit = _strike(act, frame);
  final glare = act == _Act.attack && (frame == 1 || frame == 2);
  final wing = (
    light: Ink.gray[6],
    mid: glare ? Ink.gray[6] : Ink.blue[4],
    dark: glare ? Ink.blue[4] : Ink.blue[3],
  );
  for (final right in [false, true]) {
    int at(int x) => right ? _size - x : x;
    a
      ..shape(
        [
          (at(21), 20 + y),
          (at(9), 5 + y + flap),
          (at(1), 8 + y + flap),
          (at(2), 25 + y + flap),
          (at(18), 28 + y),
        ],
        wing,
        shade: 2,
      )
      ..shape(
        [
          (at(20), 26 + y),
          (at(5), 28 + y + flap ~/ 2),
          (at(8), 41 + y),
          (at(19), 35 + y),
        ],
        Tones.blue,
        shade: 2,
      );
    // A screen in each wing.
    final x = right ? 32 : 6;
    a
      ..rect(x, 12 + y + flap, 10, 10, Ink.blue[1])
      ..rect(x + 1, 13 + y + flap, 8, 8, glare ? Ink.gray[6] : Ink.blue[5])
      ..rect(x + 2, 15 + y + flap, 6, 1, Ink.blue[3])
      ..rect(x + 2, 17 + y + flap, 4, 1, Ink.blue[3]);
  }
  a
    ..form(Tones.night, (m) {
      m
        ..oval(17, 20 + y, 14, 23, 1)
        ..oval(14, 11 + y, 20, 16, 1);
    }, shade: 2)
    ..rect(18, 32 + y, 12, 2, Ink.night[6])
    ..rect(19, 37 + y, 10, 2, Ink.night[6])
    ..path([(19, 12 + y), (15, 4 + y), (11, 5 + y)], Ink.night[6], thick: 2)
    ..path([(28, 12 + y), (32, 4 + y), (36, 5 + y)], Ink.night[6], thick: 2);
  _eye(a, 16, 15 + y, Ink.gold[4]);
  _eye(a, 25, 15 + y, Ink.gold[4], right: true);
  a.rect(20, 23 + y, 8, hit > 3 ? 4 : 1, Ink.outline);
}

/// A gloomy flame that always has more bad news.
void _doomWisp(Art a, _Act act, int frame) {
  final s = _sway(frame);
  final y = const [0, -2, -3, -1][frame];
  final hit = _strike(act, frame);
  final big = hit > 3 ? 3 : 0;
  a
    ..form(Tones.grape, (m) {
      m
        ..oval(8 - big, 14 + y, 32 + big * 2, 28, 1)
        ..poly([(9, 24 + y), (8 - s * 2, 7 + y), (19, 16 + y)], 1)
        ..poly([(17, 17 + y), (25 + s * 2, 1 + y), (32, 17 + y)], 1)
        ..poly([(30, 17 + y), (41 - s * 2, 8 + y), (39, 27 + y)], 1);
      for (var i = 0; i < 4; i++) {
        final x = 10 + i * 7;
        m.poly([
          (x, 38 + y),
          (x + 8, 38 + y),
          (x + 3 - s * 2, 46 - (i + frame) % 3 * 2),
        ], 1);
      }
    }, shade: 2)
    ..form(Tones.purple, (m) {
      m
        ..oval(13, 20 + y, 22, 19, 1)
        ..poly([(17, 23 + y), (24 + s, 9 + y), (31, 23 + y)], 1);
    });
  for (final x in [15, 26]) {
    a
      ..oval(x, 22 + y, 8, 8, Ink.outline)
      ..rect(x + 3, 25 + y, 2, 3, Ink.mint[3]);
  }
  a
    ..line(14, 22 + y, 21, 20 + y, Ink.purple[0], thick: 2)
    ..line(27, 20 + y, 33, 22 + y, Ink.purple[0], thick: 2);
  if (hit > 3) {
    a
      ..oval(17, 31 + y, 15, 9, Ink.outline)
      ..rect(21, 36 + y, 7, 3, Ink.rose[4]);
  } else {
    a.path(
      [(18, 36 + y), (21, 33 + y), (27, 33 + y), (30, 36 + y)],
      Ink.outline,
      thick: 2,
    );
  }
  // Headlines fall off it like leaves.
  for (final (i, x) in [3, 41].indexed) {
    final top = 14 + (frame * 5 + i * 9) % 22;
    a
      ..rect(x, top, 5, 6, Ink.gray[5])
      ..rect(x + 1, top + 1, 3, 1, Ink.outline)
      ..rect(x + 1, top + 3, 3, 1, Ink.gray[3]);
  }
}

/// Close one of its heads and two more open.
void _tabHydra(Art a, _Act act, int frame) {
  final s = _sway(frame);
  _feet(a, [8, 20, 31], 38, Tones.mint, act, frame);
  a
    ..form(Tones.mint, (m) {
      m
        ..oval(4, 26, 38, 17, 1)
        ..path([(38, 34), (43, 36), (44, 30 - s)], 1, thick: 3);
    }, shade: 2)
    ..oval(12, 32, 21, 10, Ink.mint[3]);
  final heads = [
    (1, 10 + s, Ink.red[2]),
    (16, 2 + (1 - s), Ink.gold[3]),
    (31, 11 + s, Ink.blue[3]),
  ];
  for (final (i, (x, top, color)) in heads.indexed) {
    a
      ..form(Tones.mint, (m) {
        m.line(x + 6, top + 10, 15 + i * 6, 29, 1, thick: 6);
      })
      // The head is a window with its tab sticking up.
      ..rect(x + 1, top, 8, 4, color)
      ..box(x, top + 3, 16, 13, Tones.mint)
      ..rect(x + 1, top + 4, 14, 2, Ink.gray[6])
      ..dots([(x + 11, top + 4), (x + 13, top + 4)], Ink.red[2]);
    for (final eye in [x + 3, x + 9]) {
      a
        ..rect(eye, top + 7, 4, 4, Ink.gray[6])
        ..rect(eye + 2, top + 8, 2, 3, Ink.outline)
        ..rect(eye, top + 6, 4, 1, Ink.outline);
    }
    final open = act == _Act.attack ? (i + frame).isEven : i == frame;
    a.rect(x + 3, top + 12, 10, open ? 4 : 1, Ink.outline);
    if (open) _teeth(a, x + 4, top + 12, 2);
  }
}
