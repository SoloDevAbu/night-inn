import 'package:night_inn/domain/balance/balance.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/time/local_date.dart';

abstract final class ProgressStrings {
  static const title = 'Progress';

  // The streak.
  static const streak = 'Streak';
  static String nights(int count) => count == 1 ? '1 night' : '$count nights';
  static String best(int count) => 'Best: ${nights(count)}';
  static String candles(int count) => switch (count) {
    0 => 'No spare candles',
    1 => '1 spare candle',
    _ => '$count spare candles',
  };
  static const noStreak = 'Your first good night starts a streak.';
  static const candleHelps =
      'A haunted or missed night burns a candle. Your streak stays whole.';
  static String noCandle(int nightsToGo) =>
      'A haunted or missed night halves your streak, but never ends it. '
      '${nightsToGo == 1 ? '1 more good night' : '$nightsToGo more good '
                'nights'} '
      'in a row for a spare candle.';
  static const roughIsFine = 'A rough night leaves your streak as it is.';

  // Choosing a week.
  static const thisWeek = 'This week';
  static const lastWeek = 'Last week';
  static const earlier = 'Earlier week';
  static const later = 'Later week';

  /// Such as 21 Dec to 27 Dec.
  static String week(LocalDate monday) =>
      '${date(monday)} to ${date(monday.addDays(6))}';
  static String date(LocalDate date) =>
      '${date.day} ${_months[date.month - 1]}';

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  // The nights of a week.
  static const timeAsleep = 'Time asleep';
  static const sleepChart =
      'Chart of the time asleep on each night. The nights are listed below.';
  static String hours(int hours) => '${hours}h';
  static const planned = 'Planned';
  static const average = 'Average';
  static const goodNights = 'Good nights';
  static const onTime = 'In bed on time';
  static String countOf(int count, int total) => '$count of $total';
  static const aboutTheSame = 'About the same as the week before.';
  static String more(String duration) =>
      '$duration more per night than the week before.';
  static String less(String duration) =>
      '$duration less per night than the week before.';
  static const emptyWeek = 'The inn stayed closed that week.';
  static const noNightYet = 'No night of this week is over yet.';
  static const nothingYet =
      'Open the inn tonight. Every night you finish shows up here.';
  static String night(LocalDate date) =>
      '${_days[date.weekday - 1]} ${ProgressStrings.date(date)}';
  static String nightDetail(String asleep, NightGrade grade) =>
      '$asleep, ${ProgressStrings.grade(grade).toLowerCase()}';
  static String dayLetter(int weekday) => _days[weekday - 1][0];
  static String grade(NightGrade grade) => switch (grade) {
    NightGrade.wonderful => 'Wonderful',
    NightGrade.good => 'Good',
    NightGrade.rough => 'Rough',
    NightGrade.haunted => 'Haunted',
  };

  static const _days = [
    'Monday',
    'Tuesday',
    'Wednesday',
    'Thursday',
    'Friday',
    'Saturday',
    'Sunday',
  ];

  // Several weeks.
  static const weekByWeek = 'Week by week';
  static const weekByWeekHint = 'A lit window for every good night.';
  static String weeksChart(LocalDate first, List<int> goodNights) =>
      'Good nights in each week from ${date(first)}: ${goodNights.join(', ')}';

  /// Good nights in a row until the next spare candle.
  static int nightsToCandle(int streak) =>
      Balance.nightsPerCandle - streak % Balance.nightsPerCandle;
}
