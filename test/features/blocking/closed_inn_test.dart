import 'dart:ui';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/blocking/block_screen_content.dart';

/// Draws the picture on the block screen. The phone shows it without Flutter,
/// so it has to be a file. To change it, edit the drawing below and run this
/// test with `--update-goldens`, which writes the file.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('the picture on the block screen is the drawing below', () async {
    final recorder = PictureRecorder();
    _paint(PixelCanvas(Canvas(recorder), scale: 1));
    await expectLater(
      recorder.endRecording().toImage(_size, _size),
      matchesGoldenFile('../../../$closedInnImage'),
    );
  });

  test('the picture is part of the app', () async {
    final file = await rootBundle.load(closedInnImage);
    final codec = await instantiateImageCodec(file.buffer.asUint8List());
    final image = (await codec.getNextFrame()).image;
    expect((image.width, image.height), (_size, _size));
  });
}

const _size = 96;

const _ghost = [
  '.........zzzz...........',
  '.......zzZZZZz..........',
  '......zZZZZZZZz.........',
  '.....zZZZZZZZZZz........',
  '.....zZZZZZZZZzzz.......',
  '....zZZZZZZZZZz.zz......',
  '....wwwwwwwwwwww.yy.....',
  '...wWWWWWWWWWWWWwyy.....',
  '...wwwwwwwwwwwwww.......',
  '...gggggggggggggg.......',
  '..ggggggggggggggss......',
  '..ggggggggggggggss......',
  '..gggeeegggeeeggss......',
  '..gggggggggggggggs......',
  '..ggppgggggggppggs......',
  '..gggggggooggggggs......',
  '..gggggggooggggggs......',
  '..ggggggggggggggss......',
  '.gggggggggggggggss......',
  '.ggggggggggggggsss......',
  '.ggggggggggggggsss......',
  '.gggggggggggggssss......',
  '.ggg.gggg.ggggsss.......',
  '..g...gg...gg..s........',
];

const _letters = <String, List<String>>{
  'C': ['.##', '#..', '#..', '#..', '.##'],
  'L': ['#..', '#..', '#..', '#..', '###'],
  'O': ['###', '#.#', '#.#', '#.#', '###'],
  'S': ['###', '#..', '###', '..#', '###'],
  'E': ['###', '#..', '##.', '#..', '###'],
  'D': ['##.', '#.#', '#.#', '#.#', '##.'],
};

void _paint(PixelCanvas art) {
  // A gable over the door, one step at a time.
  for (var row = 0; row < 18; row++) {
    art.rect(
      46 - row * 2,
      4 + row,
      4 + row * 4,
      1,
      row % 3 == 2 ? NightPalette.roofShade : NightPalette.roof,
    );
  }
  art
    ..rect(8, 22, 80, 3, NightPalette.roofShade)
    // Stone wall.
    ..rect(12, 25, 72, 65, NightPalette.wall)
    ..rect(80, 25, 4, 65, NightPalette.wallShade)
    ..rect(12, 25, 72, 2, NightPalette.wallShade);
  for (final (x, y) in const [
    (15, 32), (72, 36), (17, 46), (70, 54), (14, 62), (73, 70), //
  ]) {
    art.rect(x, y, 6, 2, NightPalette.wallShade);
  }
  // A round window in the gable, with a moon behind it.
  art
    ..rect(44, 11, 8, 8, NightPalette.wood)
    ..rect(43, 12, 10, 6, NightPalette.wood)
    ..rect(44, 12, 8, 6, NightPalette.skyMiddle)
    ..rect(47, 13, 3, 4, NightPalette.moon)
    ..rect(49, 13, 2, 2, NightPalette.skyMiddle)
    // The door and its frame.
    ..rect(28, 33, 40, 57, NightPalette.outline)
    ..rect(30, 35, 36, 55, NightPalette.wood)
    ..rect(32, 37, 32, 53, NightPalette.roofShade);
  for (final x in const [39, 47, 55]) {
    art.rect(x, 37, 1, 53, NightPalette.wood);
  }
  art
    ..rect(32, 44, 32, 2, NightPalette.wood)
    ..rect(32, 80, 32, 2, NightPalette.wood)
    ..rect(59, 66, 3, 3, NightPalette.lamp)
    ..rect(60, 69, 1, 2, NightPalette.lampDim)
    // The sign hangs from a nail.
    ..rect(47, 48, 2, 2, NightPalette.starDim);
  for (var step = 0; step < 4; step++) {
    art
      ..rect(45 - step * 2, 50 + step, 2, 1, NightPalette.starDim)
      ..rect(49 + step * 2, 50 + step, 2, 1, NightPalette.starDim);
  }
  art.frame(
    33,
    54,
    30,
    11,
    const PixelFrameColors(
      fill: NightPalette.moon,
      light: NightPalette.star,
      shade: NightPalette.lampDim,
      outline: NightPalette.outline,
    ),
  );
  for (final (index, letter) in 'CLOSED'.split('').indexed) {
    art.sprite(36 + index * 4, 57, _letters[letter]!, const {
      '#': NightPalette.outline,
    });
  }
  // Lanterns on both sides, one of them burnt out.
  for (final (x, light) in const [
    (20, NightPalette.lamp),
    (71, NightPalette.wallShade),
  ]) {
    art
      ..rect(x + 1, 39, 3, 1, NightPalette.outline)
      ..rect(x, 40, 5, 7, NightPalette.outline)
      ..rect(x + 1, 41, 3, 5, light);
  }
  // Ground, then the night watch, fast asleep in front of the door.
  art
    ..rect(4, 90, 88, 1, NightPalette.grass)
    ..rect(2, 91, 92, 5, NightPalette.ground)
    ..sprite(62, 67, _ghost, const {
      'z': NightPalette.roofShade,
      'Z': NightPalette.roof,
      'w': NightPalette.controlEdge,
      'W': NightPalette.star,
      'y': NightPalette.moon,
      'g': NightPalette.star,
      's': NightPalette.textMuted,
      'e': NightPalette.outline,
      'p': NightPalette.dangerLight,
      'o': NightPalette.starDim,
    });
  for (final (x, y, size) in const [(82, 58, 4), (87, 49, 5)]) {
    art.rect(x, y, size, 1, NightPalette.star);
    for (var step = 1; step < size - 1; step++) {
      art.rect(x + size - 1 - step, y + step, 1, 1, NightPalette.star);
    }
    art.rect(x, y + size - 1, size, 1, NightPalette.star);
  }
}
