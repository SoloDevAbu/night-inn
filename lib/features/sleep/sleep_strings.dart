import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';

abstract final class SleepStrings {
  static const openInn = 'Open the Inn';

  static const _weekdays = [
    ('Mon', 'Monday'),
    ('Tue', 'Tuesday'),
    ('Wed', 'Wednesday'),
    ('Thu', 'Thursday'),
    ('Fri', 'Friday'),
    ('Sat', 'Saturday'),
    ('Sun', 'Sunday'),
  ];

  /// [weekday] goes from [DateTime.monday] to [DateTime.sunday].
  static String shortDay(int weekday) => _weekdays[weekday - 1].$1;
  static String day(int weekday) => _weekdays[weekday - 1].$2;
  static String dayNight(int weekday) => '${day(weekday)} night';

  static String fromTo(String from, String to) => '$from to $to';
  static String duration(int hours, int minutes) => switch ((hours, minutes)) {
    (0, _) => '$minutes min',
    (_, 0) => '$hours h',
    _ => '$hours h $minutes min',
  };

  // Bedtimes.
  static const bedtimes = 'Bedtimes';
  static const noBedtime = 'Not set yet';
  static const bedtimesDiffer = 'Different on some nights';
  static const bedtimesHint =
      'Each night belongs to the evening it starts on, even if bedtime is '
      'after midnight.';
  static const openNightKeepsPlan =
      'The inn is open now. Changes start with the next night.';
  static const firstBedtimeTitle = 'When do you sleep?';
  static const firstBedtimeHint =
      'Open the inn at bedtime and close it when you wake up. You can give '
      'every night its own times later.';
  static const bedtime = 'Bedtime';
  static const wakeTime = 'Wake up';
  static const onTheseNights = 'On these nights';
  static const save = 'Save';
  static String sleepLength(String duration) => '$duration in bed';
  static String planProblem(SleepPlanProblem problem) => switch (problem) {
    SleepPlanProblem.tooShort =>
      'Even ghosts need ${duration(SleepPlan.shortest.inHours, 0)}. '
          'Pick a longer night.',
    SleepPlanProblem.tooLong =>
      'A night can be ${duration(SleepPlan.longest.inHours, 0)} at most.',
  };

  // Before the night.
  static const tonight = 'Tonight';
  static String bedtimeIn(String duration) => 'Bedtime in $duration';
  static String pastBedtime(String duration) =>
      'Bedtime was $duration ago. The beds are still warm.';
  static const bedtimeNow = 'It is bedtime. The lamps are lit.';
  static const change = 'Change bedtimes';
  static const lastNight = 'Last night';
  static String slept(String duration) => '$duration asleep';
  static String pausedHint(String wakeTime) =>
      'The night is not over. Go back to sleep and the inn stays open until '
      '$wakeTime.';
  static const pausedLate = 'You can still go back to sleep.';
  static const reopen = 'Back to sleep';
  static const earlyTitle = 'Open this early?';
  static String earlyMessage(String bedtime, String countsFrom) =>
      'Bedtime is $bedtime. Sleep counts from $countsFrom, but the night '
      'starts as soon as the inn opens.';
  static const cancel = 'Not yet';

  // During the night.
  static const inn = 'The inn is open';
  static const sleepWell = 'Sleep well. The guests are on their way.';
  static const almostMorning = 'Almost morning. Get up whenever you like.';
  static const goodMorningKeeper = 'Good morning, innkeeper!';
  static String wakeAt(String time) => 'Wake up at $time';
  static String timeLeft(String duration) => '$duration to go';
  static const closeInn = 'Close the inn';
  static const wake = "I'm awake";
  static const closeTitle = 'Close the inn now?';
  static String closeMessage(String wakeTime) =>
      'The night is not over yet. You can open the inn again until $wakeTime.';
  static const keepOpen = 'Keep it open';

  // In the morning.
  static const morning = 'Good morning';
  static const noNight = 'There is nothing to tell about this night yet.';
  static const home = 'To the inn';
  static const timeAsleep = 'Time asleep';
  static const opened = 'Opened';
  static const closed = 'Closed';
  static const onTime = 'On time';
  static String late(String duration) => '$duration late';
  static const wentToBed = 'Went to bed';
  static const slips = 'Slips';
  static const inApps = 'In unlocked apps';
  static const score = 'Score';
  static String scoreOf(int total) => '$total of 100';
  static const punctuality = 'On time';
  static const sleep = 'Sleep';
  static const calm = 'Calm';
  static String moons(int count, int of) => '$count of $of moons';
  static String grade(NightGrade grade) => switch (grade) {
    NightGrade.wonderful => 'A wonderful night',
    NightGrade.good => 'A good night',
    NightGrade.rough => 'A rough night',
    NightGrade.haunted => 'A haunted night',
  };
  static String gradeDetail(NightGrade grade) => switch (grade) {
    NightGrade.wonderful =>
      'The guests slept like stones. Even the one who is a stone.',
    NightGrade.good => 'Warm beds, quiet halls and only one floating teapot.',
    NightGrade.rough => 'Some bumps in the dark, but the inn still stands.',
    NightGrade.haunted =>
      'This one got away from us. Everyone is safe, and tonight is a new '
          'night.',
  };

  // The picture.
  static const nightScene = 'The inn asleep under the moon';
  static const morningScene = 'The sun rising over the inn';
}
