import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/design/design.dart';

import 'harness.dart';

const _red = Color(0xFFFF0000);
const _blue = Color(0xFF0000FF);

class _Bundle extends CachingAssetBundle {
  new(this.files);

  final Map<String, Uint8List> files;

  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(files[key] ?? (throw StateError('No asset $key')));
}

/// A 4x2 image: a red 2x2 frame, then a blue one.
Future<Uint8List> _png() async {
  final recorder = ui.PictureRecorder();
  PixelCanvas(Canvas(recorder), scale: 1)
    ..rect(0, 0, 2, 2, _red)
    ..rect(2, 0, 2, 2, _blue);
  final image = await recorder.endRecording().toImage(4, 2);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return bytes!.buffer.asUint8List();
}

const Map<String, Object?> _blink = {
  'x': 0,
  'y': 0,
  'width': 2,
  'height': 2,
  'frames': 2,
  'frameMs': 100,
};

Future<PixelSpriteSheet> _load(Object? json) async =>
    await PixelSpriteSheet.load(
      'assets/art/test.json',
      bundle: _Bundle({
        'assets/art/test.json': utf8.encode(jsonEncode(json)),
        'assets/art/test.png': await _png(),
      }),
    );

void main() {
  testWidgets('loads sprites from the folder of the JSON file', (tester) async {
    await tester.runAsync(() async {
      final sheet = await _load({
        'image': 'test.png',
        'sprites': {'blink': _blink},
      });
      addTearDown(sheet.dispose);
      expect(sheet['blink'].source(0), const Rect.fromLTWH(0, 0, 2, 2));
      expect(sheet['blink'].source(1), const Rect.fromLTWH(2, 0, 2, 2));
      expect(sheet['blink'].source(2), sheet['blink'].source(0));
      expect(() => sheet['nobody'], throwsArgumentError);
    });
  });

  for (final (name, sprite) in <(String, Object?)>[
    ('a missing size', {'x': 0, 'y': 0}),
    ('a negative position', {..._blink, 'x': -1}),
    ('no frames', {..._blink, 'frames': 0}),
    ('an animation without a speed', {..._blink, 'frameMs': 0}),
    ('text for a number', {..._blink, 'frames': '2'}),
    ('frames past the edge', {..._blink, 'frames': 3}),
    ('not an object', 7),
  ]) {
    testWidgets('refuses a sprite with $name', (tester) async {
      await tester.runAsync(
        () => expectLater(
          _load({
            'image': 'test.png',
            'sprites': {'bad': sprite},
          }),
          throwsA(
            isFormatException.having(
              (error) => error.message,
              'message',
              contains('"bad"'),
            ),
          ),
        ),
      );
    });
  }

  testWidgets('refuses a file without sprites', (tester) async {
    await tester.runAsync(
      () => expectLater(_load({'image': 'test.png'}), throwsFormatException),
    );
  });

  testWidgets('draws each frame in turn with hard edges', (tester) async {
    final sheet = (await tester.runAsync(
      () => _load({
        'image': 'test.png',
        'sprites': {'blink': _blink},
      }),
    ))!;
    addTearDown(sheet.dispose);
    await pumpDesign(
      tester,
      PixelSprite(sheet: sheet, name: 'blink', scale: 3, semanticLabel: 'Bat'),
    );
    expect(find.bySemanticsLabel('Bat'), findsOneWidget);
    expect(tester.getSize(find.byType(PixelSprite)), const Size(12, 12));

    Future<Set<Color>> colors() async {
      final image = await captureImage(
        tester.element(
          find.descendant(
            of: find.byType(PixelSprite),
            matching: find.byType(CustomPaint),
          ),
        ),
      );
      final bytes = (await tester.runAsync(image.toByteData))!;
      image.dispose();
      return {
        for (var i = 0; i < bytes.lengthInBytes; i += 4)
          Color.fromARGB(
            bytes.getUint8(i + 3),
            bytes.getUint8(i),
            bytes.getUint8(i + 1),
            bytes.getUint8(i + 2),
          ),
      };
    }

    // One color each: nothing blended, and nothing from the frame next to it.
    expect(await colors(), {_red});
    await tester.pump(const Duration(milliseconds: 100));
    expect(await colors(), {_blue});
  });
}
