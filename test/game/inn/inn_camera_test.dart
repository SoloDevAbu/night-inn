import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/game/inn/inn_camera.dart';
import 'package:night_inn/game/inn/inn_layout.dart';

import 'support.dart';

const _phone = Size(1080, 2000);

InnCamera cameraOn(Inn inn, [Size size = _phone]) =>
    InnCamera(inn)..resize(size);

Rect viewOf(InnCamera camera) => Rect.fromPoints(
  camera.toArt(Offset.zero),
  camera.toArt(camera.viewport.bottomRight(Offset.zero)),
);

void main() {
  test('starts with the whole lobby and bedrooms in view', () {
    for (final size in const [
      _phone,
      Size(720, 900),
      Size(1600, 1000),
      Size(400, 300),
    ]) {
      final view = viewOf(cameraOn(fullInn, size));
      for (final area in [AreaId.lobby, AreaId.bedrooms]) {
        expect(
          view.expandToInclude(InnLayout.rectOf(area)),
          view,
          reason: '$area at $size',
        );
      }
    }
  });

  test('never leaves the inn, however far the user drags', () {
    final camera = cameraOn(fullInn);
    final bounds = InnLayout.boundsOf(fullInn).inflate(1);
    for (final center in const [
      Offset(-5000, -5000),
      Offset(5000, -5000),
      Offset(5000, 5000),
      Offset(-5000, 5000),
    ]) {
      camera.moveTo((center: center, zoom: 9));
      final view = viewOf(camera);
      expect(bounds.expandToInclude(view), bounds);
    }
  });

  test('the zoom has limits, and always gives whole pixels', () {
    final camera = cameraOn(fullInn)..moveTo((center: Offset.zero, zoom: 0.01));
    expect(camera.scale, greaterThanOrEqualTo(1));
    expect(viewOf(camera).width, greaterThan(300));

    camera.moveTo((center: Offset.zero, zoom: 1000));
    expect(viewOf(camera).width, greaterThan(60));
  });

  test('zoomed out, the inn never becomes a speck', () {
    for (final size in const [
      Size(1080, 2000),
      Size(720, 1100),
      Size(1440, 2600),
      Size(2400, 450),
      Size(1600, 2300),
    ]) {
      final camera = cameraOn(fullInn, size)
        ..moveTo((center: Offset.zero, zoom: 0.01));
      final view = viewOf(camera);
      final reason = '$size shows $view';
      expect(
        camera.scale * 2,
        greaterThanOrEqualTo(camera.home.zoom),
        reason: reason,
      );
      // More sky than earth.
      final earth = view.bottom - InnLayout.boundsOf(fullInn).bottom;
      expect(earth, lessThan(view.height / 4), reason: reason);
    }
  });

  test('a pinch keeps what is under the fingers', () {
    final camera = cameraOn(fullInn)
      ..moveTo((center: const Offset(200, 0), zoom: 6));
    const fingers = Offset(300, 1200);
    final art = camera.toArt(fingers);
    for (final zoom in [6.4, 7.0, 8.7, 10.0]) {
      camera.moveTo(camera.holding(art, fingers, zoom));
      expect((camera.toArt(fingers) - art).distance, lessThan(1));
    }
  });

  test('a new size keeps the start view, or where the user is looking', () {
    final camera = cameraOn(fullInn)..resize(const Size(1080, 1500));
    expect(camera.shot, camera.home);

    camera.moveTo(camera.closeUpOf(AreaId.garden));
    final center = camera.shot.center;
    camera.resize(const Size(1080, 1400));
    expect((camera.shot.center - center).distance, lessThan(40));
  });

  test('a close-up fills the view with the room', () {
    final camera = cameraOn(fullInn);
    for (final area in AreaId.values) {
      camera.moveTo(camera.closeUpOf(area));
      final view = viewOf(camera);
      expect(view.contains(InnLayout.rectOf(area).center), isTrue);
      expect(view.width, inInclusiveRange(160, 200));
    }
  });
}
