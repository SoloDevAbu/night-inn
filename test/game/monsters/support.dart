import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/domain/inn/inn.dart';

import '../inn/support.dart';

MonsterAttack attack(
  int index,
  MonsterKind monster,
  AreaId area, {
  int damage = 8,
}) => MonsterAttack(
  nightId: 'night',
  index: index,
  monster: monster,
  area: area,
  damage: damage,
);

Future<PixelSpriteSheet> loadMonsters() =>
    PixelSpriteSheet.load('assets/sprites/monsters.json', bundle: DiskAssets());
