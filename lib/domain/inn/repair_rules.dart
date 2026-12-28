import 'dart:math';

import 'package:night_inn/domain/balance/balance.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night_score.dart';

enum RepairProblem { locked, notDamaged, notEnoughCoins }

sealed class RepairResult {
  const new();
}

final class Repaired extends RepairResult {
  const new({
    required this.inn,
    required this.wallet,
    required this.points,
    required this.cost,
  });

  final Inn inn;
  final Wallet wallet;
  final int points;
  final int cost;
}

final class RepairRefused extends RepairResult {
  const new(this.problem);

  final RepairProblem problem;
}

abstract final class RepairRules {
  /// What it costs to repair [area] completely.
  static int fullCost(Area area) => area.damage * _costPerPoint(area);

  /// Repairs as much of an area as the coins allow, so a user with few coins
  /// is never stuck.
  static RepairResult repair({
    required Inn inn,
    required Wallet wallet,
    required AreaId areaId,
  }) {
    final area = inn.areas[areaId];
    if (area == null) return const RepairRefused(RepairProblem.locked);
    if (area.damage == 0) return const RepairRefused(RepairProblem.notDamaged);

    final points = min(area.damage, wallet.coins ~/ _costPerPoint(area));
    if (points == 0) return const RepairRefused(RepairProblem.notEnoughCoins);
    final cost = points * _costPerPoint(area);
    return Repaired(
      inn: inn.mend(areaId, points),
      wallet: wallet.spend(cost)!,
      points: points,
      cost: cost,
    );
  }

  /// After a good night the staff mend the most damaged area for free.
  static Inn overnight(Inn inn, NightGrade grade) {
    final points = switch (grade) {
      NightGrade.wonderful => Balance.freeRepairWonderful,
      NightGrade.good => Balance.freeRepairGood,
      NightGrade.rough || NightGrade.haunted => 0,
    };
    final worst = inn.areas.values.reduce(
      (a, b) => b.damage > a.damage ? b : a,
    );
    return inn.mend(worst.id, points);
  }

  static int _costPerPoint(Area area) => area.level;
}
