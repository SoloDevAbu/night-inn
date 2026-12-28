import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:night_inn/data/night/night_result.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';

/// Null until the user has chosen a bedtime.
final sleepScheduleProvider = StreamProvider<SleepSchedule?>(
  (ref) => ref.watch(scheduleRepositoryProvider).watch(),
);

/// The night that is under way, if any.
final openNightProvider = StreamProvider<Night?>(
  (ref) => ref.watch(nightRepositoryProvider).watchOpen(),
);

/// The last night that paid out, which `SleepSchedule.currentOrNext` needs.
final lastSettledNightProvider = StreamProvider<PlannedNight?>(
  (ref) => ref
      .watch(streakRepositoryProvider)
      .watch()
      .map((streak) => streak.lastNight),
);

/// The nights around a day: enough to find last night and one that was closed
/// too soon.
final StreamProviderFamily<List<NightRecord>, LocalDate> recentNightsProvider =
    StreamProvider.autoDispose.family<List<NightRecord>, LocalDate>(
      (ref, today) => ref
          .watch(nightRepositoryProvider)
          .watchHistory(today.addDays(-2), today.addDays(1)),
    );

/// One night by its id, or null if there is none.
final StreamProviderFamily<NightRecord?, String> nightRecordProvider =
    StreamProvider.autoDispose.family<NightRecord?, String>((ref, id) async* {
      final nights = ref.watch(nightRepositoryProvider);
      final date = (await nights.load(id))?.night.plan.date;
      if (date == null) {
        yield null;
        return;
      }
      yield* nights
          .watchHistory(date, date)
          .map(
            (records) =>
                records.where((record) => record.night.id == id).firstOrNull,
          );
    });
