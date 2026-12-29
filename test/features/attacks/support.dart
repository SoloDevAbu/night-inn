import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';

import '../../domain/support.dart';
import '../../support/app_harness.dart';

const nightId = 'night';

Night openNight([PlannedNight? plan]) {
  final planned = plan ?? plannedNight();
  return Night.open(id: nightId, plan: planned, at: planned.bedtime);
}

/// The app with an inn and [night] saved.
Future<ProviderContainer> attacksContainer({
  required DateTime Function() now,
  Night? night,
  AppDatabase? database,
  List<RouteBase>? routes,
  List<ProviderListenable<Object?>> startup = const [],
  List<Override> overrides = const [],
}) async {
  final container = await createTestContainer(
    now: now,
    database: database,
    routes: routes ?? [],
    startup: startup,
    overrides: [timeZoneProvider.overrideWithValue(utcZone), ...overrides],
  );
  await container.read(innRepositoryProvider).create(newInn());
  if (night != null) await container.read(nightRepositoryProvider).open(night);
  return container;
}

extension AttacksContainer on ProviderContainer {
  Future<void> add(NightEvent event) =>
      read(nightRepositoryProvider)
          .change(nightId, (night) => night.withEvent(event));

  Future<List<MonsterAttack>> attacks() =>
      read(nightRepositoryProvider).loadAttacks(nightId);

  Future<int> damage() async => (await read(
    innRepositoryProvider,
  ).load())!.areas.values.fold<int>(0, (total, area) => total + area.damage);

  Future<Inn> repairAll() => read(innRepositoryProvider).change(
    (inn) => inn.areas.values.fold(
      inn,
      (inn, area) => inn.mend(area.id, area.damage),
    ),
  );
}
