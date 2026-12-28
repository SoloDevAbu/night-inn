import 'dart:io';

import 'package:flutter/services.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/game/inn/inn_scene_state.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';

/// A new inn with these areas open too, by how damaged they are.
Inn innWith(Map<AreaId, int> damage, {int seed = 7, int level = 1}) => Inn(
  id: 'inn',
  name: 'Night Inn',
  seed: seed,
  areas: [
    for (final area in {AreaId.lobby, AreaId.bedrooms, ...damage.keys})
      Area(area, level: level, damage: damage[area] ?? 0),
  ],
);

final Inn fullInn = innWith({for (final area in AreaId.values) area: 0});

InnSceneState sceneOf(Inn inn, [int guests = 0]) => InnSceneState(
  inn: inn,
  guestIds: [for (var i = 0; i < guests; i++) 'guest$i'],
);

/// Reads assets from the working copy. The asset bundle of a test keeps what it
/// loaded, which can hang the next test.
class DiskAssets extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(File(key).readAsBytesSync());
}

Future<InnSprites> loadSprites() => InnSprites.load(bundle: DiskAssets());
