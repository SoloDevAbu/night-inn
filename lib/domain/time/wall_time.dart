import 'package:night_inn/domain/core/value.dart';

/// What a clock on the wall shows, such as 22:30, in whatever time zone the
/// user is in.
final class WallTime extends Value {
  new(int hour, int minute) : minutesSinceMidnight = hour * 60 + minute {
    RangeError.checkValueInInterval(hour, 0, 23, 'hour');
    RangeError.checkValueInInterval(minute, 0, 59, 'minute');
  }

  factory fromMinutes(int minutesSinceMidnight) {
    RangeError.checkNotNegative(minutesSinceMidnight, 'minutesSinceMidnight');
    return WallTime(minutesSinceMidnight ~/ 60, minutesSinceMidnight % 60);
  }

  final int minutesSinceMidnight;

  int get hour => minutesSinceMidnight ~/ 60;
  int get minute => minutesSinceMidnight % 60;

  /// How long the clock takes to go from this time to the next [other].
  Duration until(WallTime other) => Duration(
    minutes: (other.minutesSinceMidnight - minutesSinceMidnight) % (24 * 60),
  );

  @override
  List<Object?> get props => [minutesSinceMidnight];
}
