import 'package:night_inn/domain/inn/inn.dart';

import '../art.dart';
import '../colors.dart';
import '../sheet.dart';
import 'damage.dart';
import 'indoors.dart';
import 'outskirts.dart';
import 'parts.dart';

/// How fast fire flickers, in a room and in its light.
const _fireMs = 320;

/// Every layer of every area at every level.
List<Sprite> roomSprites() => [
  for (final area in AreaId.values) ...[
    for (var level = 1; level <= Area.maxLevel; level++) ...[
      Sprite(
        '${area.name}_${level}_back',
        _back(area, level),
        frameMs: _fireMs,
      ),
      Sprite.still('${area.name}_${level}_front', _front(area, level)),
    ],
    Sprite('${area.name}_lights', _lights(area), frameMs: _fireMs),
    Sprite.still('${area.name}_locked', _locked(area)),
    ..._damageSprites(area),
  ],
];

/// Rooms with a fire flicker. The others hold still.
List<Art> _back(AreaId area, int level) => switch (area) {
  AreaId.lobby => [lobbyBack(level, 0), lobbyBack(level, 1)],
  AreaId.bedrooms => [bedroomsBack(level)],
  AreaId.kitchen => [kitchenBack(level, 0), kitchenBack(level, 1)],
  AreaId.garden => [gardenBack(level)],
  AreaId.tower => [towerBack(level)],
  AreaId.basement => [basementBack(level, 0), basementBack(level, 1)],
};

Art _front(AreaId area, int level) => switch (area) {
  AreaId.lobby => lobbyFront(level),
  AreaId.bedrooms => bedroomsFront(level),
  AreaId.kitchen => kitchenFront(level),
  AreaId.garden => gardenFront(level),
  AreaId.tower => towerFront(level),
  AreaId.basement => basementFront(level),
};

List<Art> _lights(AreaId area) => switch (area) {
  AreaId.lobby => [lobbyLights(0), lobbyLights(1)],
  AreaId.bedrooms => [bedroomsLights()],
  AreaId.kitchen => [kitchenLights(0), kitchenLights(1)],
  AreaId.garden => [gardenLights()],
  AreaId.tower => [towerLights()],
  AreaId.basement => [basementLights(0), basementLights(1)],
};

List<Sprite> _damageSprites(AreaId area) {
  final backs = [
    for (var level = 1; level <= Area.maxLevel; level++)
      _back(area, level).first,
  ];
  return [
    for (final look in DamageLook.values)
      if (look != DamageLook.none) ...[
        Sprite.still(
          '${area.name}_${look.name}_back',
          _keepSkyClear(_damage(area).back(look), backs),
        ),
        Sprite.still(
          '${area.name}_${look.name}_front',
          _damage(area).front(look),
        ),
      ],
  ];
}

/// Nothing can hang in an open window, so damage stops at its frame.
Art _keepSkyClear(Art damage, List<Art> backs) {
  for (var y = 0; y < roomHeight; y++) {
    for (var x = 0; x < roomWidth; x++) {
      if (backs.any((back) => !back.filled(x, y))) damage.px(x, y, 0);
    }
  }
  return damage;
}

DamagePainter _damage(AreaId area) => switch (area) {
  AreaId.lobby => DamagePainter(
    seed: 1,
    walls: [(60, 58), (112, 56), (92, 24)],
    drips: [(106, 16), (96, 50)],
    hole: Tones.night,
    rubble: Tones.stone,
  ),
  AreaId.bedrooms => DamagePainter(
    seed: 2,
    walls: [(64, 26), (122, 24), (44, 26)],
    drips: [(58, 18), (118, 44)],
    hole: Tones.navy,
    rubble: Tones.stone,
  ),
  AreaId.kitchen => DamagePainter(
    seed: 3,
    walls: [(62, 48), (124, 36), (90, 42)],
    drips: [(104, 34), (48, 22)],
    hole: Tones.mint,
    rubble: Tones.cloth,
  ),
  AreaId.garden => DamagePainter(
    seed: 4,
    walls: [(24, 70), (112, 70), (60, 70)],
    drips: [(74, 62), (102, 64)],
    outdoors: true,
    hole: Tones.darkLeaf,
    rubble: Tones.darkWood,
  ),
  AreaId.tower => DamagePainter(
    seed: 5,
    walls: [(68, 60), (124, 60), (10, 58)],
    drips: [(4, 46), (118, 44)],
    hole: Tones.stone,
    rubble: Tones.stone,
  ),
  AreaId.basement => DamagePainter(
    seed: 6,
    walls: [(82, 34), (122, 54), (56, 52)],
    drips: [(70, 44), (106, 48)],
    hole: Tones.iron,
    rubble: Tones.iron,
  ),
};

Art _locked(AreaId area) => switch (area) {
  AreaId.garden => _brambles(),
  AreaId.basement => _bareRock(),
  _ => _boardedUp(_back(area, 1).first),
};

/// The room as it is, but dark, dusty and nailed shut.
Art _boardedUp(Art room) {
  final a = Art(roomWidth, roomHeight);
  for (var y = 0; y < roomHeight; y++) {
    for (var x = 0; x < roomWidth; x++) {
      final color = room.get(x, y);
      final light = (color >> 16 & 0xFF) + (color >> 8 & 0xFF) + (color & 0xFF);
      a.px(x, y, switch (light) {
        _ when color == 0 => Ink.night[0],
        < 90 => Ink.outline,
        < 200 => Ink.night[0],
        < 420 => Ink.night[1],
        _ => Ink.night[2],
      });
    }
  }
  // Furniture under dust sheets.
  for (final (x, w, h) in [(14, 28, 26), (92, 34, 20)]) {
    a.form(tone(Ink.night, 5), (m) {
      m
        ..oval(x, 88 - h, w, h, 1)
        ..rect(x, 88 - h ~/ 2, w, h ~/ 2 + 2, 1);
    }, shade: 2);
    for (var i = x + 5; i < x + w - 3; i += 7) {
      a.rect(i, 80, 1, 9, Ink.night[4]);
    }
  }
  a
    ..form(Tones.wood, (m) => m.line(-4, 24, 160, 54, 1, thick: 9))
    ..form(Tones.wood, (m) => m.line(-4, 62, 160, 22, 1, thick: 9))
    ..dots([
      for (final (x, y) in [(6, 30), (150, 56), (8, 64), (150, 28)]) ...[
        (x, y),
        (x + 1, y),
        (x, y + 1),
      ],
    ], Ink.gray[5])
    // A padlock where the boards cross.
    ..form(Tones.stone, (m) {
      m
        ..oval(72, 34, 16, 18, 1)
        ..oval(75, 37, 10, 12, 0)
        ..rect(75, 43, 10, 9, 0);
    })
    ..box(69, 44, 22, 17, Tones.brass, shade: 2)
    ..rect(78, 49, 4, 4, Ink.outline)
    ..rect(79, 53, 2, 4, Ink.outline);
  paintCobweb(a, 0, 6, 20);
  paintCobweb(a, 159, 6, 16, mirror: true);
  return a;
}

/// A garden that has not been cut in a hundred years.
Art _brambles() {
  final a = Art(roomWidth, roomHeight)..rect(0, 78, roomWidth, 18, Ink.leaf[0]);
  for (var i = 0; i < 13; i++) {
    a.ball(i * 14 - 12, 36 + (i * 17) % 23, 32, 50, (
      light: Ink.leaf[2],
      mid: Ink.leaf[1],
      dark: Ink.leaf[0],
    ), shade: 2);
  }
  for (var i = 0; i < 6; i++) {
    final x = i * 28;
    final vine = [
      (x, 95),
      (x + 6, 70 - i * 3 % 8),
      (x + 18, 60 + i * 5 % 11),
      (x + 26, 76),
      (x + 34, 95),
    ];
    a.path(vine, Ink.wood[2], thick: 2);
    for (final (vx, vy) in vine) {
      a
        ..px(vx - 1, vy - 1, Ink.wood[4])
        ..px(vx + 2, vy - 2, Ink.wood[4]);
    }
  }
  a
    ..box(66, 58, 28, 16, Tones.wood)
    ..rect(78, 74, 4, 18, Ink.wood[2])
    ..rect(70, 62, 20, 2, Ink.wood[1])
    ..rect(72, 67, 15, 2, Ink.wood[1]);
  // Something is watching.
  for (final (x, y) in [(22, 62), (124, 54), (106, 70)]) {
    a
      ..rect(x, y, 2, 2, Ink.gold[3])
      ..rect(x + 5, y, 2, 2, Ink.gold[3]);
  }
  return a;
}

/// Solid ground, so nobody guesses that there is a basement.
Art _bareRock() {
  final a = Art(roomWidth, roomHeight)
    ..rect(0, 0, roomWidth, roomHeight, Ink.wood[0]);
  for (var i = 0; i < 26; i++) {
    final x = i % 6 * 27 + (i * 7) % 13;
    final y = i ~/ 6 * 20 + (i * 5) % 12;
    a.ball(x, y, 6 + i % 5 * 2, 4 + i % 3 * 2, tone(Ink.gray, 1));
  }
  for (var i = 0; i < 90; i++) {
    a.px((i * 43) % 160, (i * 29) % 96, Ink.wood[1]);
  }
  a
    ..ball(118, 62, 9, 7, Tones.bone)
    ..rect(120, 65, 2, 2, Ink.outline)
    ..rect(124, 65, 2, 2, Ink.outline)
    ..form(Tones.bone, (m) => m.line(30, 34, 40, 38, 1, thick: 2));
  return a;
}
