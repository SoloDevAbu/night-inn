import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/balance/building_prices.dart';
import 'package:night_inn/domain/inn/building_rules.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/inn/placement_rules.dart';

import 'support.dart';

void main() {
  group('BuildingRules', () {
    test('there is a price for every closed area and every upgrade', () {
      final inn = newInn();
      for (final area in AreaId.values) {
        expect(BuildingPrices.opening(area) == null, inn.isOpen(area));
      }
      expect(BuildingPrices.upgrades, hasLength(Area.maxLevel - 1));
      expect(BuildingPrices.upgrades, everyElement(isPositive));
    });

    test('the garden opens after the kitchen', () {
      final inn = newInn();
      expect(BuildingRules.canOpen(inn, AreaId.kitchen), isTrue);
      expect(BuildingRules.canOpen(inn, AreaId.garden), isFalse);
      expect(BuildingRules.opensAfter(inn, AreaId.garden), AreaId.kitchen);
      final cooking = inn.unlock(AreaId.kitchen);
      expect(BuildingRules.canOpen(cooking, AreaId.garden), isTrue);
      expect(BuildingRules.canOpen(cooking, AreaId.kitchen), isFalse);
    });

    test('nobody knows about the basement until all else is open', () {
      var inn = newInn();
      for (final area in [AreaId.kitchen, AreaId.garden, AreaId.tower]) {
        expect(BuildingRules.isKnown(inn, AreaId.basement), isFalse);
        expect(BuildingRules.canOpen(inn, AreaId.basement), isFalse);
        inn = inn.unlock(area);
      }
      expect(BuildingRules.canOpen(inn, AreaId.basement), isTrue);
    });

    test('upgrades end at the highest level and wait for repairs', () {
      for (var level = 1; level < Area.maxLevel; level++) {
        final area = Area(AreaId.lobby, level: level);
        expect(BuildingRules.canUpgrade(area), isTrue);
        expect(
          BuildingRules.upgradePrice(area),
          BuildingPrices.upgrades[level - 1],
        );
      }
      final finest = Area(AreaId.lobby, level: Area.maxLevel);
      expect(BuildingRules.canUpgrade(finest), isFalse);
      expect(BuildingRules.upgradePrice(finest), isNull);
      expect(BuildingRules.canUpgrade(Area(AreaId.lobby, damage: 1)), isFalse);
    });
  });

  group('PlacementRules', () {
    final clock = Footprint(columns: 1, rows: 4, mount: Mount.floor);
    final lights = Footprint(columns: 3, rows: 1, mount: Mount.wall);
    Placement at(int x, int y, [AreaId area = AreaId.lobby]) =>
        Placement(area: area, x: x, y: y);

    test('floor pieces stand on the floor and wall pieces stay above it', () {
      expect(PlacementRules.nearest(clock, at(-3, 0)), at(0, 2));
      expect(PlacementRules.nearest(clock, at(99, 9)), at(9, 2));
      expect(PlacementRules.nearest(lights, at(99, 9)), at(7, 4));
      expect(PlacementRules.nearest(lights, at(2, -1)), at(2, 0));
      expect(PlacementRules.fits(clock, at(0, 1), const []), isFalse);
      expect(PlacementRules.fits(lights, at(0, 5), const []), isFalse);
    });

    test('the stairs stay free, where there are any', () {
      for (final area in AreaId.values) {
        final hasStairs = area != AreaId.kitchen && area != AreaId.garden;
        expect(
          PlacementRules.fits(clock, at(8, 2, area), const []),
          !hasStairs,
          reason: area.name,
        );
        expect(PlacementRules.fits(clock, at(7, 2, area), const []), isTrue);
        // Above the door.
        expect(PlacementRules.fits(lights, at(7, 1, area), const []), isTrue);
        expect(
          PlacementRules.fits(lights, at(7, 2, area), const []),
          !hasStairs,
        );
      }
    });

    test('no two pieces share a tile, but neighbors may touch', () {
      final others = [(footprint: clock, placement: at(4, 2))];
      expect(PlacementRules.fits(clock, at(4, 2), others), isFalse);
      expect(PlacementRules.fits(clock, at(3, 2), others), isTrue);
      expect(PlacementRules.fits(clock, at(5, 2), others), isTrue);
      expect(PlacementRules.fits(lights, at(2, 2), others), isFalse);
      expect(PlacementRules.fits(lights, at(3, 1), others), isTrue);
      expect(
        PlacementRules.fits(clock, at(4, 2, AreaId.tower), others),
        isTrue,
      );
    });

    test('finds room until an area is full', () {
      final others = <Placed>[];
      while (true) {
        final spot = PlacementRules.firstFree(clock, AreaId.lobby, others);
        if (spot == null) break;
        expect(PlacementRules.fits(clock, spot, others), isTrue);
        others.add((footprint: clock, placement: spot));
      }
      expect(others, hasLength(8));
      expect(PlacementRules.firstFree(lights, AreaId.lobby, others), at(0, 1));
    });

    test('refuses a size that fits nowhere', () {
      expect(
        () => Footprint(columns: 0, rows: 1, mount: Mount.floor),
        throwsRangeError,
      );
      expect(
        () => Footprint(columns: 1, rows: 6, mount: Mount.wall),
        throwsRangeError,
      );
    });
  });
}
