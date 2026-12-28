import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/game/inn/inn_layout.dart';

import 'support.dart';

void main() {
  test('rooms never overlap', () {
    for (final a in AreaId.values) {
      for (final b in AreaId.values.where((b) => b != a)) {
        expect(
          InnLayout.rectOf(a).overlaps(InnLayout.rectOf(b)),
          isFalse,
          reason: '$a and $b',
        );
      }
    }
  });

  test('a floor and x lead back to the room', () {
    for (final area in AreaId.values) {
      final floor = InnLayout.floorOf(area);
      final left = InnLayout.originOf(area).$1;
      expect(InnLayout.areaOn(floor, left), area);
      expect(InnLayout.areaOn(floor, left + InnLayout.roomWidth - 1), area);
    }
  });

  test('a locked tower and basement stay secret', () {
    final fresh = innWith({});
    expect(InnLayout.visibleAreas(fresh), {
      AreaId.lobby,
      AreaId.bedrooms,
      AreaId.kitchen,
      AreaId.garden,
    });
    expect(InnLayout.areaAt(fresh, const Offset(80, 140)), isNull);

    final open = innWith({AreaId.basement: 0, AreaId.tower: 0});
    expect(InnLayout.visibleAreas(open), AreaId.values);
    expect(InnLayout.areaAt(open, const Offset(80, 140)), AreaId.basement);
  });

  test('the camera bounds hold every visible room', () {
    for (final inn in [innWith({}), fullInn]) {
      for (final area in InnLayout.visibleAreas(inn)) {
        final room = InnLayout.rectOf(area);
        expect(
          InnLayout.boundsOf(inn).expandToInclude(room),
          InnLayout.boundsOf(inn),
        );
      }
    }
  });

  group('guests can walk', () {
    test('in every open area', () {
      expect(InnLayout.walkableAreas(fullInn), AreaId.values.toSet());
    });

    test('in the garden only through the kitchen', () {
      expect(
        InnLayout.walkableAreas(innWith({AreaId.garden: 0})),
        isNot(contains(AreaId.garden)),
      );
    });

    test('in the lobby when everything is wrecked', () {
      expect(
        InnLayout.walkableAreas(
          innWith({AreaId.lobby: 80, AreaId.bedrooms: 80}),
        ),
        {AreaId.lobby},
      );
    });
  });
}
