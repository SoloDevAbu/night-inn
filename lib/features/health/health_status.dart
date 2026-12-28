import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ni_health/ni_health.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/features/health/app_resumed.dart';
import 'package:night_inn/features/health/health_settings.dart';
import 'package:night_inn/features/health/other_sleep.dart';
import 'package:night_inn/features/native/native.dart';

typedef HealthStatus = ({
  HealthAvailability availability,

  /// Null if Health Connect did not say.
  Set<HealthPermission>? granted,
});

final Map<NotifierProvider<SettingNotifier<bool>, bool>, HealthPermission>
_permissionOf = {
  saveNightsProvider: HealthPermission.writeSleep,
  showOtherSleepProvider: HealthPermission.readSleep,
};

/// What Night Inn can do in Health Connect right now. The user can change it
/// there at any time.
///
/// Turns a choice off once its permission has been taken back. Giving the
/// permission again for another reason must not turn it on by itself.
final FutureProvider<HealthStatus> healthStatusProvider =
    FutureProvider.autoDispose<HealthStatus>((ref) async {
      ref.watch(appResumedProvider);
      final health = ref.watch(sleepHealthProvider);
      // Looked at first, because the answer below says nothing about a choice
      // that the user makes in the meantime.
      final wasOn = [
        for (final choice in _permissionOf.keys)
          if (ref.read(choice)) (choice, ref.read(choice.notifier)),
      ];
      final availability = await health.availability();
      if (availability != HealthAvailability.available) {
        return (availability: availability, granted: null);
      }
      switch (await health.grantedPermissions()) {
        case HealthGrantsFailed():
          return (availability: availability, granted: null);
        case HealthGranted(permissions: final granted):
          for (final (choice, notifier) in wasOn) {
            if (!granted.contains(_permissionOf[choice])) {
              await notifier.set(false);
            }
          }
          return (availability: availability, granted: granted);
      }
    });

/// Notices a permission that was taken back even if the user never opens the
/// Health Connect screen.
final healthConsentProvider = FutureProvider<void>((ref) async {
  final isUsed =
      ref.watch(saveNightsProvider) || ref.watch(showOtherSleepProvider);
  if (isUsed) await ref.watch(healthStatusProvider.future);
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
