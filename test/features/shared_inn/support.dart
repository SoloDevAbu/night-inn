import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/shared_inn/fake_shared_inn_server.dart';
import 'package:night_inn/features/shared_inn/shared_inn_providers.dart';
import 'package:night_inn/features/shared_inn/shared_inn_server.dart';

final mina = Partner(id: 'mina', name: 'Mina');

const lamp = OwnedDecoration(
  id: 'lamp',
  decorationId: 'fish_tank',
  placement: Placement(area: AreaId.lobby, x: 2, y: 4),
);

/// An inn with some history.
SharedInn sharedInn({
  int coins = 300,
  int version = 3,
  Partner? partner,
  Partner? invited,
  Iterable<Area>? areas,
  List<OwnedDecoration> decorations = const [lamp],
}) => SharedInn(
  inn: Inn(
    id: 'shared',
    name: 'The Two Pillows',
    seed: 11,
    areas:
        areas ??
        [Area(AreaId.lobby, level: 2), Area(AreaId.bedrooms, damage: 30)],
  ),
  coins: coins,
  version: version,
  decorations: decorations,
  partner: partner,
  invited: invited,
);

Override sharedInnWith(FakeSharedInnServer server) =>
    sharedInnServerProvider.overrideWithValue(server);

extension SharedInnContainer on ProviderContainer {
  /// Loads the shared inn and keeps it, as a screen does.
  Future<Reply<SharedHouse>> openHouse() {
    listen(sharedHouseProvider, (_, _) {});
    return read(sharedHouseProvider.future);
  }

  SharedInn? get shownInn => switch (read(sharedHouseProvider).value) {
    Done(:final value) => value.inn,
    _ => null,
  };
}
