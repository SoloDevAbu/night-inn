import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ni_health/ni_health.dart';
import 'package:night_inn/data/night/night_result.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/features/health/app_resumed.dart';
import 'package:night_inn/features/health/health_settings.dart';
import 'package:night_inn/features/health/night_session.dart';
import 'package:night_inn/features/native/native.dart';

/// How far back nights are written, such as after the user turns it on.
const savedDays = 30;

/// Every night of the last [savedDays] days, again whenever one changes.
final StreamProvider<List<NightRecord>> _recentNightsProvider =
    StreamProvider.autoDispose<List<NightRecord>>((ref) {
      // Moves the days along, and tries again what failed.
      ref.watch(appResumedProvider);
      final today = ref
          .watch(timeZoneProvider)
          .dateAt(ref.watch(clockProvider)());
      return ref
          .watch(nightRepositoryProvider)
          // One day ahead, for someone who has flown west.
          .watchHistory(today.addDays(-savedDays), today.addDays(1));
    });

/// Keeps writing finished nights to Health Connect while the user wants it.
final nightSavingProvider = FutureProvider<void>((ref) async {
  if (!ref.watch(saveNightsProvider)) return;
  final records = await ref.watch(_recentNightsProvider.future);
  if (ref.mounted) await ref.read(nightSaverProvider).save(records);
});

final nightSaverProvider = Provider<NightSaver>(NightSaver.new);

/// Writes and deletes nights in Health Connect, one thing after the other. So
/// no night can slip in while the user is deleting them.
final class NightSaver {
  new(this._ref);

  final Ref _ref;
  Future<void> _last = Future.value();

  /// Writes those of [records] that are settled and were not written before. A
  /// settled night never changes again.
  Future<void> save(List<NightRecord> records) => _afterOthers(() async {
    final health = _ref.read(sleepHealthProvider);
    for (final NightRecord(:night, :result) in records) {
      // The user may have turned it off a moment ago.
      if (!_ref.read(saveNightsProvider)) return;
      final savedIds = _ref.read(savedNightIdsProvider);
      if (result == null || savedIds.contains(night.id)) continue;
      final session = sessionOf(night);
      if (session == null) continue;
      switch (await health.writeSleep(session)) {
        // If the app is closed before this is saved, the night is written once
        // more and replaces itself.
        case null:
          await _remember(night.id);
        // Only this night may be at fault, so try the others.
        case HealthProblem.failed:
          continue;
        case HealthProblem.permissionMissing || HealthProblem.unavailable:
          return;
      }
    }
  });

  /// Deletes every night that Night Inn wrote. Returns null when it worked.
  Future<HealthProblem?> deleteAll() =>
      _afterOthers(() => _ref.read(sleepHealthProvider).deleteAllSleep());

  /// More than the nights that [save] can be asked about, so the list stays
  /// short without forgetting one that matters.
  static const int _remembered = savedDays * 3;

  Future<void> _remember(String id) {
    final ids = [..._ref.read(savedNightIdsProvider), id];
    return _ref
        .read(savedNightIdsProvider.notifier)
        .set(
          ids.length > _remembered
              ? ids.sublist(ids.length - _remembered)
              : ids,
        );
  }

  Future<T> _afterOthers<T>(Future<T> Function() action) {
    final result = _last.then((_) => action());
    // Whoever asked for it hears about an error. The next one still runs.
    _last = result.then((_) {}, onError: (_) {});
    return result;
  }
}
