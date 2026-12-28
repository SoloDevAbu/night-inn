import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ni_health/ni_health.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/features/health/app_resumed.dart';
import 'package:night_inn/features/health/other_sleep.dart';
import 'package:night_inn/features/native/native.dart';

typedef HealthStatus = ({
  HealthAvailability availability,
  Set<HealthPermission> granted,
});

/// What Night Inn can do in Health Connect right now. The user can change it
/// there at any time.
final FutureProvider<HealthStatus> healthStatusProvider =
    FutureProvider.autoDispose<HealthStatus>((ref) async {
      ref.watch(appResumedProvider);
      final health = ref.watch(sleepHealthProvider);
      final availability = await health.availability();
      return (
        availability: availability,
        granted: availability == HealthAvailability.available
            ? await health.grantedPermissions()
            : const <HealthPermission>{},
      );
    });

/// What other apps recorded in the last week, newest first.
final FutureProvider<HealthRead> otherSleepProvider =
    FutureProvider.autoDispose<HealthRead>((ref) async {
      ref.watch(appResumedProvider);
      final now = ref.watch(clockProvider)();
      final read = await ref
          .watch(sleepHealthProvider)
          .readSleep(now.subtract(const Duration(days: 7)), now);
      return switch (read) {
        HealthReadFailed() => read,
        HealthSleep(:final sessions) => HealthSleep(sleepOfOthers(sessions)),
      };
    });
