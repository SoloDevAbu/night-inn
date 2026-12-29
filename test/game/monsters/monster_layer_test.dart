import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/game/inn/day_phase.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';
import 'package:night_inn/game/inn/inn_view.dart';
import 'package:night_inn/game/monsters/monster_layer.dart';

import '../inn/support.dart';
import 'support.dart';

void main() {
  late InnSprites sprites;
  late PixelSpriteSheet monsters;
  setUpAll(() async {
    sprites = await loadSprites();
    monsters = await loadMonsters();
  });
  tearDownAll(() {
    sprites.dispose();
    monsters.dispose();
  });

  late ValueNotifier<MonsterScene> scene;
  late MonsterLayer layer;
  setUp(() {
    scene = ValueNotifier(MonsterScene());
    layer = MonsterLayer(scene);
  });

  Future<void> show(
    WidgetTester tester,
    Inn inn, {
    bool isStill = false,
  }) async {
    const size = Size(640, 420);
    tester.view
      ..devicePixelRatio = 2
      ..physicalSize = size * 2;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: MediaQueryData(
            size: size,
            devicePixelRatio: 2,
            disableAnimations: isStill,
          ),
          child: InnView(
            sprites: sprites,
            state: sceneOf(inn),
            phase: DayPhase.night,
            semanticLabel: 'The inn',
            layers: () => [layer],
          ),
        ),
      ),
    );
    await tester.pump();
  }

  final everyKind = [
    attack(0, MonsterKind.scrollGoblin, AreaId.lobby),
    attack(1, MonsterKind.pingImp, AreaId.bedrooms),
    attack(2, MonsterKind.glareMoth, AreaId.kitchen),
    attack(3, MonsterKind.doomWisp, AreaId.tower),
    attack(4, MonsterKind.tabHydra, AreaId.garden),
  ];

  testWidgets('draws every monster in its room', (tester) async {
    await show(tester, fullInn);
    scene.value = MonsterScene(sheet: monsters, attacks: everyKind);
    await tester.pump(const Duration(milliseconds: 200));
    await expectLater(
      find.byType(InnView),
      matchesGoldenFile('goldens/monsters.png'),
    );

    // Every pose has its art.
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    scene.value = MonsterScene(sheet: monsters);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    expect(layer.cast.monsters, isEmpty);
    expect(tester.takeException(), isNull);
  });

  testWidgets('waits for the art', (tester) async {
    await show(tester, fullInn);
    scene.value = MonsterScene(attacks: everyKind);
    await tester.pump(const Duration(seconds: 1));
    expect(layer.cast.monsters, isEmpty);
    scene.value = MonsterScene(sheet: monsters, attacks: everyKind);
    expect(layer.cast.monsters, hasLength(5));
  });

  testWidgets('leaves out a monster in a room that is not there', (
    tester,
  ) async {
    await show(tester, innWith({}));
    scene.value = MonsterScene(
      sheet: monsters,
      attacks: [attack(0, MonsterKind.pingImp, AreaId.basement)],
    );
    await tester.pump(const Duration(seconds: 1));
    expect(tester.takeException(), isNull);
  });

  testWidgets('with less motion they still come and go', (tester) async {
    await show(tester, fullInn, isStill: true);
    Future<void> matches(String name) => expectLater(
      find.byType(InnView),
      matchesGoldenFile('goldens/$name.png'),
    );

    await matches('still_empty');
    scene.value = MonsterScene(
      sheet: monsters,
      attacks: everyKind,
      isStill: true,
    );
    await tester.pump();
    await matches('still_monsters');
    scene.value = MonsterScene(sheet: monsters, isStill: true);
    await tester.pump();
    await matches('still_empty');
  });

  testWidgets('a scene that is gone hears nothing any more', (tester) async {
    await show(tester, fullInn);
    await tester.pumpWidget(const SizedBox());
    scene.value = MonsterScene(sheet: monsters, attacks: everyKind);
    await tester.pump();
    expect(tester.takeException(), isNull);
  });
}
