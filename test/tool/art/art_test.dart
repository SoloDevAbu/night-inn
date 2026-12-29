import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/domain/inn/inn.dart';

import '../../../tool/art/src/art.dart';
import '../../../tool/art/src/colors.dart';
import '../../../tool/art/src/furniture.dart';
import '../../../tool/art/src/guests/common.dart';
import '../../../tool/art/src/guests/doll.dart';
import '../../../tool/art/src/guests/grand.dart';
import '../../../tool/art/src/guests/rare.dart';
import '../../../tool/art/src/guests/seasonal.dart';
import '../../../tool/art/src/guests/staff.dart';
import '../../../tool/art/src/guests/uncommon.dart';
import '../../../tool/art/src/rooms/rooms.dart';
import '../../../tool/art/src/sheet.dart';
import '../../../tool/art/src/sheets.dart';

void main() {
  late final sheets = {for (final sheet in buildSheets()) sheet.name: sheet};
  late final rooms = {for (final sprite in roomSprites()) sprite.name: sprite};

  test('the files match the drawings', () {
    const hint = 'Run dart run tool/art/build.dart';
    final files = {
      for (final file in Directory('assets/sprites').listSync())
        file.uri.pathSegments.last,
    };
    expect(files, {
      for (final name in sheets.keys) ...['$name.json', '$name.png'],
    });
    for (final sheet in sheets.values) {
      final path = 'assets/sprites/${sheet.name}';
      expect(
        File('$path.json').readAsStringSync(),
        sheet.json,
        reason: '$path.json is out of date. $hint',
      );
      // Pixels, not bytes, so that another PNG encoder makes no difference.
      final image = img.decodePng(File('$path.png').readAsBytesSync())!;
      expect((image.width, image.height), (sheet.art.width, sheet.art.height));
      final different = [
        for (final pixel in image)
          if (_argb(pixel) != sheet.art.get(pixel.x, pixel.y)) pixel,
      ].length;
      expect(different, 0, reason: '$path.png is out of date. $hint');
    }
  });

  testWidgets('the app can load every sheet', (tester) async {
    await tester.runAsync(() async {
      for (final sheet in sheets.values) {
        final loaded = await PixelSpriteSheet.load(
          'assets/sprites/${sheet.name}.json',
          bundle: rootBundle,
        );
        expect(loaded.sprites.keys, sheet.spriteNames);
        loaded.dispose();
      }
    });
  });

  test('every area has all its layers', () {
    for (final area in AreaId.values) {
      final names = [
        for (var level = 1; level <= Area.maxLevel; level++) ...[
          '${area.name}_${level}_back',
          '${area.name}_${level}_front',
        ],
        '${area.name}_lights',
        '${area.name}_locked',
        for (final look in DamageLook.values)
          if (look != DamageLook.none) ...[
            '${area.name}_${look.name}_back',
            '${area.name}_${look.name}_front',
          ],
      ];
      for (final name in names) {
        final room = rooms[name];
        expect(room, isNotNull, reason: name);
        expect((room!.width, room.height), (160, 96), reason: name);
      }
      final looks = {
        for (var level = 1; level <= Area.maxLevel; level++)
          rooms['${area.name}_${level}_back']!.frames.first.pixels.join(','),
      };
      expect(looks, hasLength(Area.maxLevel), reason: '${area.name} upgrades');
    }
  });

  test('the sky shows through the garden, tower and bedroom windows', () {
    for (var level = 1; level <= Area.maxLevel; level++) {
      for (final (name, x, y) in [
        ('garden', 60, 10),
        ('tower', 30, 30),
        ('bedrooms', 20, 32),
      ]) {
        final room = rooms['${name}_${level}_back']!.frames.first;
        expect(room.filled(x, y), isFalse, reason: '$name $level');
      }
    }
  });

  test('indoor rooms have no other holes, and floors are solid', () {
    for (final area in AreaId.values) {
      for (var level = 1; level <= Area.maxLevel; level++) {
        for (final room in rooms['${area.name}_${level}_back']!.frames) {
          for (var x = 0; x < room.width; x++) {
            for (var y = 80; y < room.height; y++) {
              expect(room.filled(x, y), isTrue, reason: '${area.name} $x $y');
            }
          }
          if (const {
            AreaId.lobby,
            AreaId.kitchen,
            AreaId.basement,
          }.contains(area)) {
            expect(room.pixels, isNot(contains(0)), reason: area.name);
          }
        }
      }
    }
  });

  test('the front layers leave the stairs door free', () {
    for (final area in [
      AreaId.lobby,
      AreaId.bedrooms,
      AreaId.tower,
      AreaId.basement,
    ]) {
      for (var level = 1; level <= Area.maxLevel; level++) {
        final front = rooms['${area.name}_${level}_front']!.frames.first;
        for (var x = 132; x < 156; x++) {
          for (var y = 44; y < 96; y++) {
            expect(front.filled(x, y), isFalse, reason: '${area.name} $level');
          }
        }
      }
    }
  });

  test('worse damage always looks worse', () {
    for (final area in AreaId.values) {
      for (final layer in ['back', 'front']) {
        final covered = [
          for (final look in DamageLook.values)
            if (look != DamageLook.none)
              rooms['${area.name}_${look.name}_$layer']!.frames.single.pixels
                  .where((color) => color != 0)
                  .length,
        ];
        expect(covered.first, greaterThan(20));
        expect(covered[1], greaterThan(covered[0]));
        expect(covered[2], greaterThan(covered[1]));
      }
    }
  });

  test('rubble in front of guests never reaches their faces', () {
    for (final area in AreaId.values) {
      final wrecked = rooms['${area.name}_wrecked_front']!.frames.single;
      expect(wrecked.top, greaterThanOrEqualTo(69), reason: area.name);
    }
  });

  test('no damage hangs in an open window or in the sky', () {
    for (final area in AreaId.values) {
      for (final look in DamageLook.values.skip(1)) {
        final damage = rooms['${area.name}_${look.name}_back']!.frames.single;
        for (var level = 1; level <= Area.maxLevel; level++) {
          final room = rooms['${area.name}_${level}_back']!.frames.first;
          for (var i = 0; i < room.pixels.length; i++) {
            if (room.pixels[i] == 0 && damage.pixels[i] != 0) {
              fail('${area.name} $look covers the sky at level $level');
            }
          }
        }
      }
    }
  });

  test('fire flickers in step with its light', () {
    for (final area in [AreaId.lobby, AreaId.kitchen, AreaId.basement]) {
      final lights = rooms['${area.name}_lights']!;
      for (var level = 1; level <= Area.maxLevel; level++) {
        final back = rooms['${area.name}_${level}_back']!;
        expect(lights.frames, hasLength(back.frames.length));
        expect(lights.frameMs, back.frameMs);
        // Drawing the opaque part of the light must leave a room as it was.
        for (final (index, light) in lights.frames.indexed) {
          final room = back.frames[index];
          for (var y = 50; y < light.height; y++) {
            for (var x = 0; x < light.width; x++) {
              final color = light.get(x, y);
              if (color >> 24 == 0xFF) {
                expect(color, room.get(x, y), reason: '${area.name} $x $y');
              }
            }
          }
        }
      }
    }
  });

  test('no character is cut off at the edge of its frame', () {
    final cut = <String>{};
    for (final name in ['guests', 'staff', 'monsters']) {
      final sheet = sheets[name]!;
      final (width, height) = name == 'monsters' ? (48, 48) : (24, 32);
      const rims = {0, Ink.outline};
      for (final sprite in sheet.spriteNames) {
        final strip = _strip(sheet, sprite);
        final glow = _glows[sprite.substring(0, sprite.lastIndexOf('_'))];
        for (var i = 0; i < strip.width * height; i++) {
          final x = i % strip.width;
          final y = i ~/ strip.width;
          final column = x % width;
          final edge =
              column == 0 || column == width - 1 || y == 0 || y == height - 1;
          final color = strip.get(x, y);
          if (edge && !rims.contains(color) && color != glow) {
            cut.add(
              '$sprite ${column == 0
                  ? 'left'
                  : column == width - 1
                  ? 'right'
                  : y == 0
                  ? 'top'
                  : 'bottom'}',
            );
          }
        }
      }
    }
    expect(cut, isEmpty);

    // A rim can have the same color as a guest, so look below it as well.
    for (final guests in [
      commonGuests,
      uncommonGuests,
      rareGuests,
      grandGuests,
      seasonalGuests,
      staff,
    ]) {
      for (final MapEntry(key: id, value: draw) in guests.entries) {
        for (final action in DollAction.values) {
          for (var frame = 0; frame < action.frames; frame++) {
            final doll = Doll(action, frame);
            draw(doll);
            for (var y = 0; y < dollHeight; y++) {
              for (final layer in [doll.body, doll.feet]) {
                if (layer.filled(0, y) || layer.filled(dollWidth - 1, y)) {
                  cut.add('$id ${action.name}');
                }
              }
            }
          }
        }
      }
    }
    expect(cut, isEmpty);
  });

  test('every guest is one of a kind and has all actions', () async {
    final ids = [
      ...commonGuests.keys,
      ...uncommonGuests.keys,
      ...rareGuests.keys,
      ...grandGuests.keys,
      ...seasonalGuests.keys,
    ];
    expect(ids.toSet(), hasLength(ids.length));
    expect(ids.length, greaterThanOrEqualTo(60));
    final sheet = sheets['guests']!;
    expect(sheet.spriteNames, {
      for (final id in ids) ...['${id}_idle', '${id}_walk', '${id}_sleep'],
    });
    final pictures = <String>{};
    for (final id in ids) {
      for (final (action, frames) in [('idle', 4), ('walk', 4), ('sleep', 2)]) {
        final art = _strip(sheet, '${id}_$action');
        expect((art.width, art.height), (24 * frames, 32), reason: id);
        expect(art.pixels.any((color) => color != 0), isTrue, reason: id);
      }
      pictures.add(_strip(sheet, '${id}_idle').pixels.join(','));
    }
    expect(pictures, hasLength(ids.length));
  });

  test('characters who walk keep their feet on the last row', () {
    final sheet = sheets['guests']!;
    for (final id in ['tuft', 'gnorman', 'yvonne_yeti', 'vera_vault']) {
      expect(_strip(sheet, '${id}_idle').bottom, 31, reason: id);
    }
    expect(_strip(sheets['staff']!, 'innkeeper_idle').height, 32);
  });

  test('sleepers are lifted to the top of the frame', () {
    final sheet = sheets['guests']!;
    for (final name in sheet.spriteNames.where((n) => n.endsWith('_sleep'))) {
      expect(_strip(sheet, name).top, lessThanOrEqualTo(1), reason: name);
    }
  });

  test('every monster has all actions', () {
    expect(sheets['monsters']!.spriteNames, {
      for (final kind in MonsterKind.values) ...[
        '${kind.name}_idle',
        '${kind.name}_move',
        '${kind.name}_attack',
      ],
    });
  });

  test('furniture fills whole tiles', () {
    for (final piece in furnitureSprites()) {
      expect(piece.width % 16, 0, reason: piece.name);
      expect(piece.height % 16, 0, reason: piece.name);
    }
    for (final piece in furnitureSprites().where(
      (piece) => floorPieces.containsKey(piece.name),
    )) {
      expect(
        piece.frames.first.bottom,
        greaterThanOrEqualTo(piece.height - 2),
        reason: '${piece.name} floats',
      );
    }
  });

  test('sprites and screens share their night colors', () {
    for (final color in [
      NightPalette.skyTop,
      NightPalette.panel,
      NightPalette.wall,
      NightPalette.wallShade,
      NightPalette.starDim,
      NightPalette.star,
    ]) {
      expect(Ink.night, contains(color.toARGB32()));
    }
    expect(Ink.outline, NightPalette.outline.toARGB32());
    expect(Ink.gold, contains(NightPalette.lamp.toARGB32()));
    expect(Ink.rose, contains(NightPalette.roof.toARGB32()));
  });

  group('Sheet', () {
    Sprite block(String name, int size) => Sprite.still(
      name,
      Art(size, size)..rect(0, 0, size, size, Ink.outline),
    );

    test('does not let sprites overlap', () {
      final sheet = Sheet.pack('test', [
        for (var i = 1; i < 12; i++) block('b$i', i),
      ], width: 20);
      final total = [for (var i = 1; i < 12; i++) i * i]
          .fold(0, (sum, area) => sum + area);
      expect(sheet.art.pixels.where((color) => color != 0), hasLength(total));
    });

    test('refuses what cannot work', () {
      expect(
        () => Sheet.pack('test', [block('a', 2), block('a', 3)]),
        throwsArgumentError,
      );
      expect(
        () => Sheet.pack('test', [block('a', 30)], width: 20),
        throwsArgumentError,
      );
      expect(() => Sprite('a', [Art(2, 2), Art(2, 2)]), throwsArgumentError);
      expect(
        () => Sprite('a', [Art(2, 2), Art(3, 2)], frameMs: 100),
        throwsArgumentError,
      );
    });
  });

  test('an outline surrounds a shape without covering it', () {
    final art = Art(4, 4)
      ..px(1, 1, Ink.gold[3])
      ..outline(Ink.outline);
    expect(art.get(1, 1), Ink.gold[3]);
    expect([
      art.get(0, 1),
      art.get(2, 1),
      art.get(1, 0),
      art.get(1, 2),
    ], everyElement(Ink.outline));
    expect(art.filled(0, 0), isFalse);
  });
}

/// The rim colors of the guests who shine.
final Map<String, int> _glows = {
  for (final MapEntry(key: id, value: draw) in {
    ...grandGuests,
    ...seasonalGuests,
  }.entries)
    id: ?_glowOf(draw),
};

int? _glowOf(DrawDoll draw) {
  final doll = Doll(DollAction.idle, 0);
  draw(doll);
  return doll.glow;
}

int _argb(img.Pixel pixel) =>
    pixel.a.toInt() << 24 |
    pixel.r.toInt() << 16 |
    pixel.g.toInt() << 8 |
    pixel.b.toInt();

/// All frames of one sprite, cut out of its sheet.
Art _strip(Sheet sheet, String name) {
  final (:x, :y, :width, :height) = sheet.place(name);
  final art = Art(width, height);
  for (var row = 0; row < height; row++) {
    for (var column = 0; column < width; column++) {
      art.px(column, row, sheet.art.get(x + column, y + row));
    }
  }
  return art;
}
