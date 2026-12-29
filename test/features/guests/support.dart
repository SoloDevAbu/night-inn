import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/guests/guests.dart';

const _content = [
  'assets/content/guests/guests.json',
  'assets/content/events/guests.json',
];

/// Everyone, also those who only come to a festival.
final testCatalog = GuestCatalog([
  for (final path in _content)
    ...GuestCatalog.parse(File(path).readAsStringSync()).profiles,
]);

/// The real guests with one simple picture for all of them, so that new art
/// does not change these tests.
Future<TestGuestAssets> testGuestAssets() async {
  const colors = {
    '#': NightPalette.star,
    'o': NightPalette.outline,
    '~': NightPalette.controlEdge,
  };
  final recorder = ui.PictureRecorder();
  final canvas = PixelCanvas(ui.Canvas(recorder), scale: 1);
  for (var frame = 0; frame < 4; frame++) {
    canvas
      ..rect(frame * 24 + 6, 8 + frame % 2, 12, 22, colors['#']!)
      ..rect(frame * 24 + 8, 6 + frame % 2, 8, 2, colors['#']!)
      ..rect(frame * 24 + 9, 12 + frame % 2, 2, 3, colors['o']!)
      ..rect(frame * 24 + 14, 12 + frame % 2, 2, 3, colors['o']!)
      ..rect(frame * 24 + 6, 28 + frame % 2, 12, 2, colors['~']!);
  }
  final image = await recorder.endRecording().toImage(96, 32);
  final png = await image.toByteData(format: ui.ImageByteFormat.png);
  image.dispose();
  return TestGuestAssets({
    for (final path in _content) path: File(path).readAsBytesSync(),
    'assets/sprites/guests.png': png!.buffer.asUint8List(),
    'assets/sprites/guests.json': utf8.encode(
      jsonEncode({
        'image': 'guests.png',
        'sprites': {
          for (final guest in testCatalog.guests)
            '${guest.id}_idle': {
              'x': 0,
              'y': 0,
              'width': 24,
              'height': 32,
              'frames': 4,
              'frameMs': 250,
            },
        },
      }),
    ),
  });
}

class TestGuestAssets extends CachingAssetBundle {
  new(this.files);

  final Map<String, Uint8List> files;

  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(files[key] ?? (throw StateError('No asset $key')));
}
