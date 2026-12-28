import 'dart:math' as math;
import 'dart:ui';

import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/game/inn/inn_layout.dart';

/// Where the camera looks: a center in art pixels, and how many device pixels
/// an art pixel is wide.
typedef InnShot = ({Offset center, double zoom});

/// Keeps the camera on the inn, and every art pixel a whole number of device
/// pixels wide so that nothing is ever blurred.
class InnCamera {
  new(this._inn);

  Inn _inn;
  Size _viewport = Size.zero;
  InnShot _shot = (center: Offset.zero, zoom: 1);
  bool _isHome = true;

  /// The size of the scene in device pixels.
  Size get viewport => _viewport;

  /// Device pixels per art pixel.
  int get scale => _shot.zoom.round();

  InnShot get shot => _shot;

  /// The device pixel of the inn's (0, 0) that is at the top left of the view.
  (int, int) get corner => (
    (_shot.center.dx * scale - _viewport.width / 2).round(),
    (_shot.center.dy * scale - _viewport.height / 2).round(),
  );

  Rect get _bounds => InnLayout.boundsOf(_inn);

  double get _minZoom => _fit(_bounds.size);

  double get _maxZoom => math.max(_minZoom, 2 * _fit(const Size(160, 96)));

  double _fit(Size art) => math.max(
    1,
    math
        .min(_viewport.width / art.width, _viewport.height / art.height)
        .floorToDouble(),
  );

  /// The lobby and what is above it.
  InnShot get home {
    const sides = 32;
    const column = Size(InnLayout.roomWidth + sides + 0.0, 224);
    final zoom = _fit(column);
    final halfHeight = _viewport.height / zoom / 2;
    final ground = InnLayout.rectOf(AreaId.lobby).bottom + 24;
    return _keepInside((
      center: Offset(
        InnLayout.roomWidth / 2,
        math.max(_bounds.center.dy, ground - halfHeight),
      ),
      zoom: zoom,
    ));
  }

  InnShot closeUpOf(AreaId area) => _keepInside((
    center: InnLayout.rectOf(area).center,
    zoom: _fit(const Size(InnLayout.roomWidth + 8.0, InnLayout.roomHeight + 8)),
  ));

  /// Starts at [home], and stays there on a new size until the user moves.
  void resize(Size viewport) {
    if (viewport == _viewport || viewport.isEmpty) return;
    final factor = _viewport.isEmpty ? 1 : viewport.width / _viewport.width;
    _viewport = viewport;
    _shot = _isHome
        ? home
        : _keepInside((center: _shot.center, zoom: _shot.zoom * factor));
  }

  void follow(Inn inn) {
    _inn = inn;
    if (_viewport.isEmpty) return;
    _shot = _isHome ? home : _keepInside(_shot);
  }

  void moveTo(InnShot shot) {
    _shot = _keepInside(shot);
    _isHome = _shot == home;
  }

  /// The art pixel at a device pixel of the view.
  Offset toArt(Offset devicePixel) {
    final (left, top) = corner;
    return Offset(
      (left + devicePixel.dx) / scale,
      (top + devicePixel.dy) / scale,
    );
  }

  /// The shot that shows [art] at [devicePixel].
  InnShot holding(Offset art, Offset devicePixel, double zoom) {
    final kept = zoom.clamp(_minZoom, _maxZoom);
    return (
      center:
          art -
          (devicePixel - _viewport.center(Offset.zero)) / kept.roundToDouble(),
      zoom: kept,
    );
  }

  InnShot _keepInside(InnShot shot) {
    final zoom = shot.zoom.clamp(_minZoom, _maxZoom);
    final half = _viewport / zoom.roundToDouble() / 2;
    final bounds = _bounds;
    double keep(double value, double low, double high) =>
        low > high ? (low + high) / 2 : value.clamp(low, high);
    return (
      center: Offset(
        keep(
          shot.center.dx,
          bounds.left + half.width,
          bounds.right - half.width,
        ),
        keep(
          shot.center.dy,
          bounds.top + half.height,
          bounds.bottom - half.height,
        ),
      ),
      zoom: zoom,
    );
  }
}
