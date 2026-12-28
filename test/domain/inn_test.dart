import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/balance/balance.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/inn/repair_rules.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/night/night_score.dart';

import 'support.dart';

void main() {
  group('Inn', () {
    test('damage stops before an area is gone, and mending at none', () {
      final hurt = newInn().hurt(AreaId.lobby, 500);
      expect(hurt.areas[AreaId.lobby]!.damage, Balance.maxAreaDamage);
      expect(Balance.maxAreaDamage, lessThan(Area.maxDamage));
      expect(hurt.mend(AreaId.lobby, 500), newInn());
    });

    test('loads damage saved under a higher limit', () {
      const damage = Balance.maxAreaDamage + 10;
      final inn = Inn(
        id: 'a',
        name: 'b',
        seed: 1,
        areas: [Area(AreaId.lobby, damage: damage)],
      );
      expect(inn.hurt(AreaId.lobby, 5), inn);
      expect(inn.mend(AreaId.lobby, 5).areas[AreaId.lobby]!.damage, damage - 5);
      final attacks = AttackRules.pending(
        inn: inn,
        night: finishedNight(slips: 2),
        earlier: [],
      );
      expect(attacks.map((attack) => attack.damage), [0, 0]);
    });

    test('unlocking again keeps the level', () {
      final inn = newInn().unlock(AreaId.garden).levelUp(AreaId.garden);
      expect(inn.unlock(AreaId.garden), inn);
      expect(inn.areas[AreaId.garden]!.level, 2);
    });

    test('damage and repairs keep the level', () {
      final inn = newInn().levelUp(AreaId.lobby);
      final after = inn.hurt(AreaId.lobby, 30).mend(AreaId.lobby, 10);
      expect(
        after.areas[AreaId.lobby],
        Area(AreaId.lobby, level: 2, damage: 20),
      );
    });

    test('refuses mistakes', () {
      expect(() => newInn().hurt(AreaId.tower, 1), throwsStateError);
      expect(() => newInn().hurt(AreaId.lobby, -1), throwsRangeError);
      expect(() => newInn().mend(AreaId.lobby, -1), throwsRangeError);
      expect(
        () => Inn(id: 'a', name: 'b', seed: 1, areas: []),
        throwsArgumentError,
      );
      var inn = newInn();
      for (var i = 1; i < Area.maxLevel; i++) {
        inn = inn.levelUp(AreaId.lobby);
      }
      expect(() => inn.levelUp(AreaId.lobby), throwsRangeError);
    });

    test('looks worse as damage grows', () {
      expect([0, 1, 25, 55, Area.maxDamage].map(DamageLook.of), [
        DamageLook.none,
        DamageLook.scuffed,
        DamageLook.broken,
        DamageLook.wrecked,
        DamageLook.wrecked,
      ]);
    });
  });

  group('AttackRules', () {
    List<MonsterAttack> pending(
      Inn inn,
      Night night, [
      List<MonsterAttack> earlier = const [],
    ]) => AttackRules.pending(inn: inn, night: night, earlier: earlier);
    int damage(Inn inn) =>
        inn.areas.values.fold(0, (total, area) => total + area.damage);

    test('a calm night has no attacks', () {
      expect(pending(newInn(), finishedNight()), isEmpty);
    });

    test('an emergency unlock causes no attack', () {
      final plan = plannedNight();
      final night = Night.open(id: 'n', plan: plan, at: plan.bedtime)
          .withEvent(EmergencyUnlocked(plan.bedtime))
          .withEvent(BlockedAppOpened(plan.wakeTime));
      expect(pending(newInn(), night), isEmpty);
    });

    test('attacks get stronger until the limit for the night', () {
      final attacks = pending(newInn(), finishedNight(slips: 10));
      expect(attacks, hasLength(10));
      expect(attacks.map((attack) => attack.damage), [
        8,
        10,
        12,
        10,
        ...List.filled(6, 0),
      ]);
      final inn = AttackRules.apply(newInn(), attacks);
      expect(damage(inn), Balance.maxNightDamage);
    });

    test('attacks saved one by one match attacks made all at once', () {
      final night = finishedNight(slips: 6);
      final all = pending(newInn(), night);
      final saved = <MonsterAttack>[];
      var inn = newInn();
      for (var slips = 1; slips <= 6; slips++) {
        final next = pending(inn, finishedNight(slips: slips), saved);
        expect(next, hasLength(1));
        inn = AttackRules.apply(inn, next);
        saved.addAll(next);
        expect(pending(inn, finishedNight(slips: slips), saved), isEmpty);
      }
      expect(saved, all);
    });

    test('the order of the saved areas does not matter', () {
      final areas = [for (final id in AreaId.values) Area(id)];
      Inn inn(Iterable<Area> areas) =>
          Inn(id: 'a', name: 'b', seed: 3, areas: areas);
      final night = finishedNight(slips: 6);
      expect(pending(inn(areas), night), pending(inn(areas.reversed), night));
    });

    test('a wrecked inn takes no more damage', () {
      final wrecked = newInn()
          .hurt(AreaId.lobby, 100)
          .hurt(AreaId.bedrooms, 100);
      final attacks = pending(wrecked, finishedNight(slips: 3));
      expect(attacks.map((attack) => attack.damage), [0, 0, 0]);
    });

    test('refuses attacks from another night', () {
      final earlier = pending(newInn(), finishedNight(slips: 1));
      final other = finishedNight(plan: plannedNight(1), slips: 2);
      expect(() => pending(newInn(), other, earlier), throwsArgumentError);
    });
  });

  group('RepairRules', () {
    RepairResult repair(Inn inn, int coins, [AreaId area = AreaId.lobby]) =>
        RepairRules.repair(inn: inn, wallet: Wallet(coins), areaId: area);
    final hurt = newInn().levelUp(AreaId.lobby).hurt(AreaId.lobby, 30);

    test('repairs everything and takes the full cost', () {
      expect(RepairRules.fullCost(hurt.areas[AreaId.lobby]!), 60);
      final result = repair(hurt, 100) as Repaired;
      expect(result.inn, newInn().levelUp(AreaId.lobby));
      expect((result.points, result.cost, result.wallet.coins), (30, 60, 40));
    });

    test('repairs what the coins allow', () {
      final result = repair(hurt, 5) as Repaired;
      expect((result.points, result.cost, result.wallet.coins), (2, 4, 1));
      expect(result.inn.areas[AreaId.lobby]!.damage, 28);
    });

    test('says why it cannot repair', () {
      RepairProblem problem(RepairResult result) =>
          (result as RepairRefused).problem;
      expect(problem(repair(hurt, 1)), RepairProblem.notEnoughCoins);
      expect(problem(repair(newInn(), 9)), RepairProblem.notDamaged);
      expect(problem(repair(hurt, 9, AreaId.tower)), RepairProblem.locked);
    });

    test('good nights mend the worst area for free', () {
      final inn = hurt.hurt(AreaId.bedrooms, 50);
      int bedrooms(NightGrade grade) =>
          RepairRules.overnight(inn, grade).areas[AreaId.bedrooms]!.damage;
      expect(bedrooms(NightGrade.wonderful), 35);
      expect(bedrooms(NightGrade.good), 40);
      expect(bedrooms(NightGrade.rough), 50);
      expect(bedrooms(NightGrade.haunted), 50);
      expect(RepairRules.overnight(newInn(), NightGrade.good), newInn());
    });
  });

  test('a decoration can be placed and put back in storage', () {
    const owned = OwnedDecoration(id: '1', decorationId: 'lamp');
    const spot = Placement(area: AreaId.lobby, x: 2, y: 3);
    final placed = owned.placeAt(spot);
    expect(placed.placement, spot);
    expect(placed.store(), owned);
  });
}
