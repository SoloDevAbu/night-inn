import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ni_health/ni_health_fake.dart';
import 'package:night_inn/data/game/game_repository.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/features/native/native.dart';

import '../../domain/support.dart';

/// Noon after the usual night of 1 June 2026.
final noon = DateTime.utc(2026, 6, 2, 12);

FakeSleepHealth healthOf(ProviderContainer container) =>
    container.read(sleepHealthProvider) as FakeSleepHealth;

/// Saves a night that is over, but not yet settled.
Future<Night> addNight(ProviderContainer container, [int days = 0]) async {
  final plan = plannedNight(days);
  final nights = container.read(nightRepositoryProvider);
  final night = await nights.open(
    Night.open(id: 'night-${plan.date}', plan: plan, at: plan.bedtime),
  );
  return await nights.change(night.id, (it) => it.close(plan.wakeTime));
}

Future<void> settle(ProviderContainer container, Night night) async {
  final outcome = await container
      .read(gameRepositoryProvider)
      .settle(
        night.id,
        now: night.closedAt!.add(const Duration(hours: 1)),
        catalog: catalog,
        activeEventIds: {},
      );
  if (outcome is TooEarlyToSettle || outcome is EarlierNightWaiting) {
    throw StateError('Could not settle: $outcome');
  }
}
