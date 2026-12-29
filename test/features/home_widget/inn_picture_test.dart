import 'dart:typed_data';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/home_widget/inn_picture.dart';
import 'package:night_inn/game/inn/day_phase.dart';
import 'package:night_inn/game/inn/inn_layout.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';

import '../../game/inn/support.dart';

const _drawables =
    '../../../packages/ni_widget/android/src/main/res/drawable-nodpi';

void main() {
  late InnSprites sprites;
  setUpAll(() async => sprites = await loadSprites());
  tearDownAll(() => sprites.dispose());

  /// The new inn at night, as wide as the air left of it allows.
  final evening = Rect.fromLTRB(
    InnLayout.boundsOf(innWith({})).left,
    innPictureFocus.top - 24,
    InnLayout.roomWidth + 56,
    innPictureFocus.bottom,
  );

  Future<void> matches(
    WidgetTester tester,
    Future<Image> Function() paint,
    String file,
  ) async {
    final image = (await tester.runAsync(paint))!;
    addTearDown(image.dispose);
    await expectLater(image, matchesGoldenFile(file));
  }

  testWidgets('paints all of the inn at one pixel each', (tester) async {
    await matches(
      tester,
      () => paintInn(sprites, sceneOf(fullInn), DayPhase.night),
      'goldens/night.png',
    );
  });

  testWidgets('shows damage by day', (tester) async {
    await matches(
      tester,
      () => paintInn(
        sprites,
        sceneOf(innWith({AreaId.lobby: 80, AreaId.bedrooms: 30})),
        DayPhase.day,
      ),
      'goldens/damaged.png',
    );
  });

  testWidgets('tells where the lobby and bedrooms are', (tester) async {
    for (final inn in [innWith({}), fullInn]) {
      final picture = (await tester.runAsync(
        () => drawInnPicture(sprites, sceneOf(inn), DayPhase.dawn),
      ))!;
      final size = (await tester.runAsync(() => _sizeOf(picture.png)))!;
      final bounds = InnLayout.boundsOf(inn);
      expect(size, bounds.size);
      final focus = Rect.fromLTWH(
        picture.focusLeft + bounds.left,
        picture.focusTop + bounds.top,
        picture.focusWidth.toDouble(),
        picture.focusHeight.toDouble(),
      );
      for (final area in [AreaId.lobby, AreaId.bedrooms]) {
        final room = InnLayout.rectOf(area);
        expect(focus.expandToInclude(room), focus);
      }
      expect(bounds.expandToInclude(focus), bounds);
    }
  });

  // The two pictures that the phone shows before the app has sent any. They are
  // made here, so that they change together with the art.
  testWidgets('the built-in pictures match the art', (tester) async {
    Future<Image> paint() =>
        paintInn(sprites, sceneOf(innWith({})), DayPhase.night, area: evening);
    await matches(tester, paint, '$_drawables/ni_widget_inn.png');
    await matches(tester, () async {
      final inn = await paint();
      final preview = await _enlarge(inn, 3);
      inn.dispose();
      return preview;
    }, '$_drawables/ni_widget_preview.png');
  });
}

Future<Size> _sizeOf(Uint8List png) async {
  final codec = await instantiateImageCodec(png);
  final image = (await codec.getNextFrame()).image;
  final size = Size(image.width.toDouble(), image.height.toDouble());
  image.dispose();
  codec.dispose();
  return size;
}

/// Launchers would blur a small picture.
Future<Image> _enlarge(Image image, int scale) async {
  final recorder = PictureRecorder();
  Canvas(recorder)
    ..scale(scale.toDouble())
    ..drawImage(image, Offset.zero, Paint()..isAntiAlias = false);
  final picture = recorder.endRecording();
  final large = await picture.toImage(
    image.width * scale,
    image.height * scale,
  );
  picture.dispose();
  return large;
}
