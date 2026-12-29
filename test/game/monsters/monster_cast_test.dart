import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/game/inn/inn_layout.dart';
import 'package:night_inn/game/monsters/monster_cast.dart';

import 'support.dart';

void main() {
  late MonsterCast cast;
  setUp(() => cast = MonsterCast());

  void show(List<MonsterAttack> attacks, {bool isStill = false}) =>
      cast.update(attacks, isStill: isStill);

  test('a monster attacks at once, and never leaves its room', () {
    for (final area in AreaId.values) {
      cast = MonsterCast();
      show([attack(0, MonsterKind.pingImp, area)]);
      final monster = cast.monsters.single;
      expect(monster.pose, MonsterPose.attack);
      final room = InnLayout.rectOf(area);
      final poses = <MonsterPose>{};
      for (var i = 0; i < 2000; i++) {
        cast.step();
        poses.add(monster.pose);
        expect(monster.x - 24, greaterThanOrEqualTo(room.left));
        expect(monster.x + 24, lessThanOrEqualTo(room.right));
        expect(monster.y, room.top + InnLayout.floorY);
      }
      expect(poses, {MonsterPose.idle, MonsterPose.move, MonsterPose.attack});
    }
  });

  test('each kind is there once, where it attacked last', () {
    show([
      attack(0, MonsterKind.pingImp, AreaId.lobby),
      attack(1, MonsterKind.glareMoth, AreaId.lobby),
    ]);
    for (var i = 0; i < 60; i++) {
      cast.step();
    }
    expect(cast.monsters.first.pose, isNot(MonsterPose.attack));
    show([
      attack(0, MonsterKind.pingImp, AreaId.lobby),
      attack(1, MonsterKind.glareMoth, AreaId.lobby),
      attack(2, MonsterKind.pingImp, AreaId.bedrooms),
    ]);
    expect(cast.monsters, hasLength(2));
    expect(cast.monsters.first.area, AreaId.bedrooms);
    expect(cast.monsters.first.pose, MonsterPose.attack);
  });

  test('an update without news changes nothing', () {
    final attacks = [attack(0, MonsterKind.pingImp, AreaId.lobby)];
    show(attacks);
    for (var i = 0; i < 10; i++) {
      cast.step();
    }
    show(attacks);
    expect(cast.monsters.single.poseSteps, 10);
  });

  test('all of them run out when the night is over', () {
    show([
      for (final kind in MonsterKind.values)
        attack(kind.index, kind, AreaId.values[kind.index + 1]),
    ]);
    show([]);
    expect(
      cast.monsters.map((monster) => monster.pose),
      everyElement(MonsterPose.flee),
    );
    var steps = 0;
    while (cast.monsters.isNotEmpty && steps < 200) {
      cast.step();
      steps++;
    }
    expect(steps, inInclusiveRange(1, 199));
  });

  test('one that is on its way out comes back if the night goes on', () {
    final attacks = [attack(0, MonsterKind.tabHydra, AreaId.lobby)];
    show(attacks);
    show([]);
    show(attacks);
    expect(cast.monsters.single.pose, MonsterPose.attack);
  });

  test('without motion they are gone at once', () {
    show([attack(0, MonsterKind.tabHydra, AreaId.lobby)], isStill: true);
    expect(cast.monsters, hasLength(1));
    show([], isStill: true);
    expect(cast.monsters, isEmpty);
  });
}
