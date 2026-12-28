import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/night/night_result.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/streak/streak.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/features/progress/week_progress.dart';
import 'package:night_inn/features/sleep/sleep.dart';

/// How many weeks the chart of several weeks shows.
const shownWeeks = 8;

/// The time that the screen goes by. Invalidated when the app comes back.
final Provider<DateTime> progressTimeProvider = Provider.autoDispose<DateTime>(
  (ref) => ref.watch(clockProvider)(),
);

/// The Monday of the week that the user picked, or null for the newest one.
final NotifierProvider<PickedWeek, LocalDate?> pickedWeekProvider =
    NotifierProvider.autoDispose<PickedWeek, LocalDate?>(PickedWeek.new);

final class PickedWeek extends Notifier<LocalDate?> {
  @override
  LocalDate? build() => null;

  /// Showing the [newest] week again means following it from then on.
  void show(LocalDate monday, {required LocalDate newest}) =>
      state = monday < newest ? monday : null;
}

/// The week on the screen and the ones before it.
final class Progress extends Value {
  const new({
    required this.weeks,
    required this.thisWeek,
    required this.hasOlder,
    required this.newest,
  });

  /// [shownWeeks] weeks, oldest first. The last one is on the screen.
  final List<WeekProgress> weeks;

  /// The Monday of the week that it is now.
  final LocalDate thisWeek;

  /// The Monday of the last week that there is to see.
  final LocalDate newest;

  final bool hasOlder;
  bool get hasNewer => week.monday < newest;

  WeekProgress get week => weeks.last;
  WeekProgress get weekBefore => weeks[weeks.length - 2];

  /// Whether not a single night is over yet.
  bool get isEmpty =>
      !hasOlder && !hasNewer && weeks.every((week) => week.nights.isEmpty);

  @override
  List<Object?> get props => [weeks, thisWeek, newest, hasOlder];
}

final StreamProvider<Progress> progressProvider =
    StreamProvider.autoDispose<Progress>((ref) {
      final nights = ref.watch(nightRepositoryProvider);
      final picked = ref.watch(pickedWeekProvider);
      final now = ref.watch(progressTimeProvider);
      final zone = ref.watch(timeZoneProvider);
      final schedule = ref.watch(sleepScheduleProvider.future);
      final today = zone.dateAt(now);
      final thisWeek = weekOf(today);
      final from = (picked ?? thisWeek.addDays(-7)).addDays(
        -7 * (shownWeeks - 1),
      );

      List<NightSummary> summaries(List<NightRecord> records) => [
        for (final record in records) ?NightSummary.of(record, now),
      ];

      return nights.watchHistory(from, thisWeek.addDays(6)).asyncMap((
        records,
      ) async {
        final ended = summaries(records);
        // Until the night of Monday is over, the week that has just ended is
        // the interesting one.
        final plan = (await schedule)?.nightOf(thisWeek, zone);
        final hasBegun =
            ended.any((night) => night.date >= thisWeek) ||
            (plan == null ? today > thisWeek : !now.isBefore(plan.wakeTime));
        final newest = hasBegun ? thisWeek : thisWeek.addDays(-7);
        final shown = picked != null && picked < newest ? picked : newest;
        final hasOlder =
            ended.any((night) => night.date < shown) ||
            // Only after a break of many weeks.
            summaries(
              await nights.loadHistory(LocalDate(1970, 1, 1), from.addDays(-1)),
            ).isNotEmpty;
        return Progress(
          weeks: [
            for (var back = shownWeeks - 1; back >= 0; back--)
              WeekProgress(shown.addDays(-7 * back), ended),
          ],
          thisWeek: thisWeek,
          hasOlder: hasOlder,
          newest: newest,
        );
      });
    });

final StreamProvider<Streak> _savedStreakProvider =
    StreamProvider.autoDispose<Streak>(
      (ref) => ref.watch(streakRepositoryProvider).watch(),
    );

/// The streak as it is now, which can differ from the saved one: nights that
/// are over but not settled count already, and so do missed ones.
final FutureProvider<Streak> currentStreakProvider =
    FutureProvider.autoDispose<Streak>((ref) async {
      final nights = ref.watch(nightRepositoryProvider);
      final now = ref.watch(progressTimeProvider);
      final zone = ref.watch(timeZoneProvider);
      final savedStreak = ref.watch(_savedStreakProvider.future);
      final savedSchedule = ref.watch(sleepScheduleProvider.future);
      // Counts again when a night opens, ends or changes.
      ref.watch(recentNightsProvider(zone.dateAt(now)));

      var streak = await savedStreak;
      final schedule = await savedSchedule;

      // The same steps as GameRepository.settle.
      Future<Streak> before(PlannedNight plan) async =>
          switch (await nights.loadSettledBefore(plan)) {
            null => streak,
            final settled => streak.resumedFrom(settled),
          };

      PlannedNight? upcoming;
      for (final night in await nights.loadUnsettled()) {
        if (night.isFromWrongClock(now)) continue;
        if (!night.canSettle(now)) {
          // Still under way, so it is not missed.
          upcoming = night.plan;
          break;
        }
        streak = (await before(night.plan))
            .record(night.plan, NightScore.of(night).grade);
      }
      upcoming ??= schedule?.currentOrNext(
        now,
        zone,
        lastSettled: streak.lastNight,
      );
      if (upcoming == null) return streak;
      return (await before(upcoming)).asOf(upcoming);
    });
