import 'package:flutter/widgets.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/domain/time/wall_time.dart';
import 'package:night_inn/features/sleep/sleep_strings.dart';

/// Such as 11:00 PM, or 23:00 if the phone is set to 24 hours.
String formatTime(BuildContext context, WallTime time) {
  final minute = '${time.minute}'.padLeft(2, '0');
  if (MediaQuery.alwaysUse24HourFormatOf(context)) {
    return '${'${time.hour}'.padLeft(2, '0')}:$minute';
  }
  final period = time.hour < 12 ? DesignStrings.am : DesignStrings.pm;
  return '${(time.hour + 11) % 12 + 1}:$minute $period';
}

/// Shows an instant on the clock of a place that is [offset] ahead of UTC.
String formatInstant(BuildContext context, DateTime utc, Duration offset) {
  final local = utc.add(offset);
  return formatTime(context, WallTime(local.hour, local.minute));
}

String formatPlan(BuildContext context, SleepPlan plan) => SleepStrings.fromTo(
  formatTime(context, plan.bedtime),
  formatTime(context, plan.wakeTime),
);

/// Such as 7 h 45 min, in whole minutes. Less than none counts as none.
String formatDuration(Duration duration) {
  final minutes = duration.isNegative ? 0 : duration.inMinutes;
  return SleepStrings.duration(minutes ~/ 60, minutes % 60);
}
