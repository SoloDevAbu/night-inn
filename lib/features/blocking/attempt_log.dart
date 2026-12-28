import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ni_blocking/ni_blocking.dart';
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
    final today = timeZone.dateAt(ref.watch(clockProvider)());
    final nights = await ref
        .watch(nightRepositoryProvider)
        // Tomorrow too, for a night after a flight west.
        .loadHistory(today.addDays(-_days), today.addDays(1));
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

  /// Forgets which apps were tried and when. The game keeps how often the user
  /// slipped, without names.
  Future<void> clear() async {
    final blocker = ref.read(appBlockerProvider);
    final nights = await future;
    // The game has not counted what happened a moment ago yet.
    await ref.read(nightBlockingProvider.notifier).sync();
    for (final night in nights) {
      await blocker.deleteEvents(night.id);
    }
    if (ref.mounted) ref.invalidateSelf();
  }
}
