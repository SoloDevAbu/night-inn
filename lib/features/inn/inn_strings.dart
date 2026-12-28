import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/game/inn/day_phase.dart';

abstract final class InnStrings {
  /// Tells screen reader users what the scene shows.
  static String describe(Inn inn, DayPhase phase, int guests) => [
    '${inn.name} ${_phase(phase)}.',
    switch (guests) {
      0 => 'The innkeeper is waiting for guests.',
      1 => '1 guest is staying.',
      _ => '$guests guests are staying.',
    },
    for (final area in inn.areas.values)
      if (area.look != DamageLook.none)
        '${_area(area.id)} ${_damage(area.look)}.',
  ].join(' ');

  static String _phase(DayPhase phase) => switch (phase) {
    DayPhase.night => 'at night',
    DayPhase.dawn => 'at dawn',
    DayPhase.day => 'by day',
    DayPhase.dusk => 'at dusk',
  };

  static String _area(AreaId area) => switch (area) {
    AreaId.lobby => 'The lobby is',
    AreaId.bedrooms => 'The bedrooms are',
    AreaId.kitchen => 'The kitchen is',
    AreaId.garden => 'The garden is',
    AreaId.tower => 'The tower is',
    AreaId.basement => 'The basement is',
  };

  static String _damage(DamageLook look) => switch (look) {
    DamageLook.none => 'fine',
    DamageLook.scuffed => 'a little scuffed',
    DamageLook.broken => 'damaged',
    DamageLook.wrecked => 'badly wrecked',
  };
}
