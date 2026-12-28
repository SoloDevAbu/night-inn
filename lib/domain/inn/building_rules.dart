import 'package:night_inn/domain/balance/building_prices.dart';
import 'package:night_inn/domain/inn/inn.dart';

/// Decides what can be built next.
abstract final class BuildingRules {
  /// Whether the user may know that [area] exists. The basement stays a secret
  /// until the rest of the inn is open.
  static bool isKnown(Inn inn, AreaId area) =>
      area != AreaId.basement ||
      AreaId.values.every(
        (other) => other == AreaId.basement || inn.isOpen(other),
      );

  /// The area that has to open before [area] can. Null if nothing is in the
  /// way.
  static AreaId? opensAfter(Inn inn, AreaId area) =>
      // The way to the garden leads through the kitchen.
      area == AreaId.garden && !inn.isOpen(AreaId.kitchen)
      ? AreaId.kitchen
      : null;

  static bool canOpen(Inn inn, AreaId area) =>
      !inn.isOpen(area) && isKnown(inn, area) && opensAfter(inn, area) == null;

  /// What the next level of [area] costs. Null at the highest level.
  static int? upgradePrice(Area area) => area.level == Area.maxLevel
      ? null
      : BuildingPrices.upgrades[area.level - 1];

  /// A damaged room is repaired first. That is cheaper for the user, because
  /// repairs cost more with every level.
  static bool canUpgrade(Area area) =>
      area.level < Area.maxLevel && area.damage == 0;
}
