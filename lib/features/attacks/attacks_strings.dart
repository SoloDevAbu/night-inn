import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/domain/inn/inn.dart';

abstract final class AttacksStrings {
  static String name(MonsterKind kind) => switch (kind) {
    MonsterKind.scrollGoblin => 'Scroll Goblin',
    MonsterKind.pingImp => 'Ping Imp',
    MonsterKind.glareMoth => 'Glare Moth',
    MonsterKind.doomWisp => 'Doom Wisp',
    MonsterKind.tabHydra => 'Tab Hydra',
  };

  static String area(AreaId area) => switch (area) {
    AreaId.lobby => 'the lobby',
    AreaId.bedrooms => 'the bedrooms',
    AreaId.kitchen => 'the kitchen',
    AreaId.garden => 'the garden',
    AreaId.tower => 'the tower',
    AreaId.basement => 'the basement',
  };

  /// Such as "the lobby, the kitchen and the tower".
  static String areas(Iterable<AreaId> areas) {
    final names = [...areas.map(area)];
    if (names.length < 2) return names.join();
    return '${names.take(names.length - 1).join(', ')} and ${names.last}';
  }

  // During the night.
  static String loose(MonsterKind kind, AreaId where) =>
      'A ${name(kind)} is in ${area(where)}!';
  static String manyLoose(int monsters) => '$monsters monsters are in the inn!';
  static const goToBed =
      'Put the phone down and no more will come. The mess can wait until '
      'morning.';
  static const leavesSoon =
      'It is morning. They run off when you close the inn.';

  // In the morning.
  static const title = 'Uninvited guests';
  static const none = 'No monsters last night. Even the cellar was quiet.';

  static String deed(MonsterKind kind) => switch (kind) {
    MonsterKind.scrollGoblin => 'It wanted to see just one more room.',
    MonsterKind.pingImp => 'It rang every bell and answered none.',
    MonsterKind.glareMoth => 'It left every light on. At full brightness.',
    MonsterKind.doomWisp => 'It read bad news to the furniture.',
    MonsterKind.tabHydra => 'It opened every door and closed none.',
  };

  static String wrecked(Iterable<AreaId> where) =>
      'Made a mess in ${areas(where)}.';
  static const onlyNoise = 'It broke nothing and only made a scene.';
  static const limit =
      'The staff barred the doors after that. One night can only do so much '
      'damage.';
  static const repair = 'Go and repair';
  static const repaired = 'Everything they broke is as good as new.';
}
