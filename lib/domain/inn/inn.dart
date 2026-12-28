import 'dart:math';

import 'package:night_inn/domain/balance/balance.dart';
import 'package:night_inn/domain/core/value.dart';

/// Stored by name, so do not rename.
enum AreaId { lobby, bedrooms, kitchen, garden, tower, basement }

/// How bad an area looks.
enum DamageLook {
  none,
  scuffed,
  broken,
  wrecked;

  factory of(int damage) => switch (damage) {
    0 => none,
    < 25 => scuffed,
    < 55 => broken,
    _ => wrecked,
  };
}

/// One open area of the inn.
final class Area extends Value {
  new(this.id, {this.level = 1, this.damage = 0}) {
    RangeError.checkValueInInterval(level, 1, maxLevel, 'level');
    RangeError.checkValueInInterval(damage, 0, maxDamage, 'damage');
  }

  static const maxLevel = 5;

  /// The end of the scale. Monsters stop at [Balance.maxAreaDamage], so some of
  /// every area always stays standing.
  static const maxDamage = 100;

  final AreaId id;

  /// Only goes up. Damage never lowers it.
  final int level;
  final int damage;

  /// How much more damage monsters can do here.
  int get headroom => max(0, Balance.maxAreaDamage - damage);

  DamageLook get look => DamageLook.of(damage);

  @override
  List<Object?> get props => [id, level, damage];
}

/// The inn's areas and how they are doing.
///
/// There is no way to close an area or lower its level, because progress is
/// never lost.
final class Inn extends Value {
  new({
    required this.id,
    required this.name,
    required this.seed,
    required Iterable<Area> areas,
  }) : areas = _inOrder(areas) {
    if (!this.areas.containsKey(AreaId.lobby)) {
      throw ArgumentError('An inn always has a lobby');
    }
  }

  /// A new inn. [seed] makes this inn's guests and monsters its own.
  factory fresh({
    required String id,
    required String name,
    required int seed,
  }) => Inn(
    id: id,
    name: name,
    seed: seed,
    areas: [Area(AreaId.lobby), Area(AreaId.bedrooms)],
  );

  /// Sorted, because the rules pick areas at random by position. The order in
  /// which the database returns them must not change the result.
  static Map<AreaId, Area> _inOrder(Iterable<Area> areas) => Map.unmodifiable({
    for (final area in [
      ...areas,
    ]..sort((a, b) => a.id.index.compareTo(b.id.index)))
      area.id: area,
  });

  final String id;
  final String name;
  final int seed;

  /// The open areas. One that is missing is still locked.
  final Map<AreaId, Area> areas;

  bool isOpen(AreaId area) => areas.containsKey(area);

  Inn rename(String name) =>
      Inn(id: id, name: name, seed: seed, areas: areas.values);

  /// Opens a new area. An area that is already open stays as it is.
  Inn unlock(AreaId area) => isOpen(area) ? this : _with(Area(area));

  Inn levelUp(AreaId area) {
    final current = _open(area);
    return _with(Area(area, level: current.level + 1, damage: current.damage));
  }

  /// Adds damage, as far as the area's [Area.headroom] goes.
  Inn hurt(AreaId id, int points) {
    final area = _open(id);
    return _withDamage(
      area,
      area.damage + min(_positive(points), area.headroom),
    );
  }

  /// Takes damage away, down to none.
  Inn mend(AreaId id, int points) {
    final area = _open(id);
    return _withDamage(area, max(0, area.damage - _positive(points)));
  }

  Inn _withDamage(Area area, int damage) =>
      _with(Area(area.id, level: area.level, damage: damage));

  Area _open(AreaId area) =>
      areas[area] ?? (throw StateError('${area.name} is still locked'));

  int _positive(int points) => RangeError.checkNotNegative(points, 'points');

  Inn _with(Area area) => Inn(
    id: id,
    name: name,
    seed: seed,
    areas: {...areas, area.id: area}.values,
  );

  @override
  List<Object?> get props => [id, name, seed, areas];
}
