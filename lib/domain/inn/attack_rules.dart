import 'dart:math';

import 'package:night_inn/domain/balance/balance.dart';
import 'package:night_inn/domain/core/seeded_random.dart';
import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night.dart';

/// Stored by name, so do not rename.
enum MonsterKind { scrollGoblin, pingImp, glareMoth, doomWisp, tabHydra }

/// One monster visit during a night.
final class MonsterAttack extends Value {
  const new({
    required this.nightId,
    required this.index,
    required this.monster,
    required this.area,
    required this.damage,
  });

  /// Together with [index], this identifies the attack.
  final String nightId;
  final int index;
  final MonsterKind monster;
  final AreaId area;

  /// Zero once the night's limit is reached: the monster only makes a scene.
  final int damage;

  @override
  List<Object?> get props => [nightId, index, monster, area, damage];
}

/// Turns slips into monster attacks.
abstract final class AttackRules {
  /// The attacks that [night] has earned and that are not in [earlier] yet.
  ///
  /// [inn] already includes the damage of the [earlier] ones. Asking again
  /// after a restart gives the same attacks, so saving them together with the
  /// damage makes each count exactly once.
  static List<MonsterAttack> pending({
    required Inn inn,
    required Night night,
    required List<MonsterAttack> earlier,
  }) {
    if (earlier.any((attack) => attack.nightId != night.id)) {
      throw ArgumentError('Holds attacks from another night', 'earlier');
    }
    final attacks = <MonsterAttack>[];
    var current = inn;
    var budget =
        Balance.maxNightDamage -
        earlier.fold<int>(0, (total, attack) => total + attack.damage);
    for (var index = earlier.length; index < night.slips; index++) {
      final random = SeededRandom.from([
        inn.seed,
        night.plan.bedtime.millisecondsSinceEpoch,
        index,
      ]);
      final monster =
          MonsterKind.values[random.nextInt(MonsterKind.values.length)];
      final area =
          random.pickWeighted(
            current.areas.values,
            (area) => Area.maxDamage - area.damage,
          ) ??
          current.areas[AreaId.lobby]!;
      final strength =
          Balance.firstAttackDamage + index * Balance.extraDamagePerAttack;
      final damage = min(
        min(strength, Area.maxDamage - area.damage),
        max(budget, 0),
      );
      attacks.add(
        MonsterAttack(
          nightId: night.id,
          index: index,
          monster: monster,
          area: area.id,
          damage: damage,
        ),
      );
      current = current.hurt(area.id, damage);
      budget -= damage;
    }
    return attacks;
  }

  static Inn apply(Inn inn, Iterable<MonsterAttack> attacks) =>
      attacks.fold(inn, (inn, attack) => inn.hurt(attack.area, attack.damage));
}
