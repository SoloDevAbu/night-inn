import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ni_blocking/ni_blocking.dart';
import 'package:night_inn/data/night/night_result.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/features/blocking/night_blocking.dart';
import 'package:night_inn/features/native/native.dart';

/// What happened in one night, oldest first.
@immutable
class LoggedNight {
  const new({required this.id, required this.date, required this.entries});

  final String id;
  final LocalDate date;
  final List<LogEntry> entries;
}

@immutable
class LogEntry {
  const new({required this.localTime, required this.kind, this.appName});

  /// What the clock on the wall showed.
  final DateTime localTime;
  final BlockingEventKind kind;

  /// Null if the app is gone. Private: never log it or send it anywhere.
  final String? appName;
}

/// The nights of the last 30 days in which something happened, newest first.
///
/// The names of apps are only on this screen and in the blocking plugin, never
/// in the database.
final AsyncNotifierProvider<AttemptLog, List<LoggedNight>> attemptLogProvider =
    AsyncNotifierProvider.autoDispose<AttemptLog, List<LoggedNight>>(
      AttemptLog.new,
      retry: (_, _) => null,
    );

class AttemptLog extends AsyncNotifier<List<LoggedNight>> {
  static const _days = 30;

  @override
  Future<List<LoggedNight>> build() async {
    final blocker = ref.watch(appBlockerProvider);
    final timeZone = ref.watch(timeZoneProvider);
    // Something may happen while the log is open.
    final news = blocker.newEvents().listen(
      (_) => ref.invalidateSelf(),
      // Reported by the one who blocks.
      onError: (_, _) {},
    );
    ref.onDispose(news.cancel);
    final nights = await _loadNights();
    final names = {
      for (final app in await blocker.blockableApps()) app.id: app.name,
    };
    return [
      for (final record in nights.reversed)
        if ([
              for (final event in await blocker.events(record.night.id))
                if (event.kind != BlockingEventKind.finished)
                  LogEntry(
                    localTime: event.at.add(timeZone.offsetAt(event.at)),
                    kind: event.kind,
                    appName: names[event.appId],
                  ),
            ]
            case final entries when entries.isNotEmpty)
          LoggedNight(
            id: record.night.id,
            date: record.night.plan.date,
            entries: entries,
          ),
    ];
  }

  Future<List<NightRecord>> _loadNights() {
    final today = ref.read(timeZoneProvider).dateAt(ref.read(clockProvider)());
    return ref
        .read(nightRepositoryProvider)
        // Tomorrow too, for a night after a flight west.
        .loadHistory(today.addDays(-_days), today.addDays(1));
  }

  /// Forgets which apps were tried and when, also what is not on the screen
  /// yet. Returns false if something is left.
  Future<bool> clear() async {
    final blocking = ref.read(nightBlockingProvider.notifier);
    try {
      final nights = await _loadNights();
      return await blocking.deleteEvents([
        for (final record in nights) record.night.id,
      ]);
    } on Exception catch (error, stack) {
      reportBlockingFailure(error, stack);
      return false;
    } finally {
      if (ref.mounted) ref.invalidateSelf();
    }
  }
}
