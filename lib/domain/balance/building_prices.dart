import 'package:night_inn/domain/inn/inn.dart';

/// What building costs, in coins. A good night pays about 60 to 130.
abstract final class BuildingPrices {
  /// Null for the areas that every inn starts with.
  static int? opening(AreaId area) => switch (area) {
    AreaId.lobby || AreaId.bedrooms => null,
    AreaId.kitchen => 150,
    AreaId.garden => 300,
    AreaId.tower => 500,
    AreaId.basement => 800,
  };

  /// The price of going from each level to the next, from level 1 on.
  static const upgrades = [60, 120, 300, 600];
}
