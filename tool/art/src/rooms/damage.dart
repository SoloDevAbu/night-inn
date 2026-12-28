import 'package:night_inn/domain/core/seeded_random.dart';
import 'package:night_inn/domain/inn/inn.dart';

import '../art.dart';
import '../colors.dart';
import 'parts.dart';

/// What monsters leave behind in one area, in two layers: the marks on wall and
/// floor behind everyone, and the rubble in front. Each look adds to the last.
class DamagePainter {
  new({
    required this.seed,
    required this.walls,
    required this.drips,
    required this.hole,
    required this.rubble,
    this.outdoors = false,
  });

  final int seed;

  /// Where the wall can be hit: (x, y) of the middle of each spot.
  final List<(int, int)> walls;

  /// Where slime hangs once the area is broken, and once it is wrecked.
  final List<(int, int)> drips;

  /// What shows through a hole in the wall.
  final Tone hole;
  final Tone rubble;

  /// The garden has no walls, so there the monsters dig instead.
  final bool outdoors;

  static const Tone _slime = (
    light: 0xFFB9E07F,
    mid: 0xFF7FB862,
    dark: 0xFF4F8A52,
  );

  Art back(DamageLook look) {
    final a = Art(roomWidth, roomHeight);
    _claws(a, walls[0]);
    // Small footprints that are clearly not a guest's.
    for (var i = 0; i < 6; i++) {
      final at = 28 + i * 17;
      final row = i.isEven ? 87 : 92;
      a
        ..rect(at, row, 3, 2, Ink.leaf[1])
        ..dots([
          (at - 1, row - 1),
          (at + 1, row - 2),
          (at + 3, row - 1),
        ], Ink.leaf[1]);
    }
    if (look.index >= DamageLook.broken.index) {
      _crack(a, walls[1]);
      _claws(a, walls[2]);
      _hole(a, walls[1], 6);
      _slimeDrip(a, drips[0], 9);
    }
    if (look.index >= DamageLook.wrecked.index) {
      _hole(a, walls[0], 11);
      _hole(a, walls[2], 8);
      _crack(a, walls[0]);
      _crack(a, walls[2]);
      _slimeDrip(a, drips[1], 13);
    }
    return a;
  }

  Art front(DamageLook look) {
    final a = Art(roomWidth, roomHeight);
    _crumbs(a, 10, seed);
    if (look.index >= DamageLook.broken.index) {
      _crumbs(a, 24, seed + 1);
      // Loose planks.
      a
        ..form(Tones.wood, (m) => m.line(34, 91, 56, 87, 1, thick: 4))
        ..form(Tones.wood, (m) => m.line(112, 88, 128, 93, 1, thick: 3))
        ..dots([(36, 92), (54, 89), (114, 89)], Ink.gray[5]);
    }
    if (look.index >= DamageLook.wrecked.index) _pileRubble(a);
    return a;
  }

  void _pileRubble(Art a) {
    for (final (x, size) in [(20, 9), (72, 11), (118, 8)]) {
      a
        ..form(rubble, (m) {
          m
            ..oval(x - size, 94 - size, size * 2, size * 2, 1)
            ..oval(x - size * 2, 97 - size, size * 2, size * 2, 1)
            ..oval(x, 96 - size, size * 2, size * 2, 1);
        })
        ..rect(x - 4, 92 - size ~/ 2, 5, 3, rubble.dark)
        ..rect(x + 4, 94 - size ~/ 2, 4, 2, rubble.light);
    }
    a
      ..form(Tones.darkWood, (m) {
        m
          ..line(58, 90, 84, 70, 1, thick: 5)
          ..line(88, 92, 74, 74, 1, thick: 4);
      })
      ..form(_slime, (m) {
        m
          ..oval(92, 86, 26, 7, 1)
          ..oval(108, 88, 16, 6, 1);
      })
      ..dots([(98, 88), (99, 88), (112, 90)], Ink.gray[6]);
  }

  void _claws(Art a, (int, int) at) {
    final (x, y) = at;
    for (var i = 0; i < 3; i++) {
      a
        ..line(x + i * 5, y - 7, x + i * 5 - 5, y + 7, Ink.outline, thick: 2)
        ..line(x + i * 5 + 2, y - 7, x + i * 5 - 3, y + 7, hole.light);
    }
  }

  void _crack(Art a, (int, int) at) {
    if (outdoors) return;
    final (x, y) = at;
    a
      ..path([
        (x, y),
        (x + 6, y - 7),
        (x + 4, y - 12),
        (x + 11, y - 18),
      ], Ink.outline)
      ..path([(x, y), (x - 8, y + 4), (x - 10, y + 11)], Ink.outline)
      ..path([(x, y), (x + 9, y + 5), (x + 15, y + 4)], Ink.outline);
  }

  /// A star-shaped hole, never a neat circle.
  void _hole(Art a, (int, int) at, int size) {
    final (x, y) = at;
    if (outdoors) {
      _dig(a, x, size);
      return;
    }
    List<(int, int)> star(int r) => [
      (x - r, y - r ~/ 3),
      (x - r ~/ 2, y - r ~/ 2),
      (x - r ~/ 3, y - r),
      (x + r ~/ 4, y - r * 2 ~/ 3),
      (x + r, y - r * 3 ~/ 4),
      (x + r * 2 ~/ 3, y),
      (x + r, y + r ~/ 2),
      (x + r ~/ 4, y + r * 2 ~/ 3),
      (x, y + r),
      (x - r ~/ 2, y + r * 2 ~/ 3),
      (x - r, y + r * 2 ~/ 3),
      (x - r * 2 ~/ 3, y + r ~/ 4),
    ];
    a
      ..poly(star(size + 1), hole.mid)
      ..poly(star(size), Ink.outline)
      ..poly(star(size * 2 ~/ 3), hole.dark);
  }

  /// A hole in the lawn with the earth thrown up beside it.
  void _dig(Art a, int x, int size) {
    a
      ..form(rubble, (m) {
        m
          ..oval(x - size - 4, 82 - size ~/ 2, size + 6, size, 1)
          ..oval(x + 2, 83 - size ~/ 2, size + 4, size - 1, 1);
      })
      ..oval(x - size, 80, size * 2, 6, Ink.outline)
      ..rect(x - size + 3, 85, size * 2 - 6, 1, rubble.light);
  }

  void _slimeDrip(Art a, (int, int) at, int size) {
    final (x, y) = at;
    a.form(_slime, (m) {
      m
        ..rect(x, y, size, 4, 1)
        ..rect(x + 1, y, 2, size, 1)
        ..rect(x + size ~/ 2, y, 3, size + 5, 1)
        ..rect(x + size - 2, y, 2, size - 2, 1);
    });
  }

  void _crumbs(Art a, int count, int salt) {
    final random = SeededRandom.from([seed, salt]);
    for (var i = 0; i < count; i++) {
      final x = random.nextInt(roomWidth - 4);
      final y = 84 + random.nextInt(10);
      a
        ..rect(x, y, 2 + random.nextInt(2), 2, rubble.mid)
        ..px(x, y, rubble.light);
    }
  }
}
