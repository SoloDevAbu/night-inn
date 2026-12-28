import 'package:night_inn/domain/core/utc.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/wall_time.dart';

/// Turns wall-clock times into instants and back.
abstract class LocalTimeZone {
  const new();

  /// How far local time is ahead of UTC at [utc].
  Duration offsetAt(DateTime utc);

  LocalDate dateAt(DateTime utc) {
    final local = requireUtc(utc, 'utc').add(offsetAt(utc));
    return LocalDate(local.year, local.month, local.day);
  }

  /// The instant when clocks show [time] on [date].
  ///
  /// When clocks go back and show it twice, this is the first one. When clocks
  /// go forward and skip it, this is as much later as the clocks jumped, so
  /// 02:30 becomes 03:30.
  DateTime instantOf(LocalDate date, WallTime time) {
    final asUtc = DateTime.utc(
      date.year,
      date.month,
      date.day,
      time.hour,
      time.minute,
    );
    const day = Duration(days: 1);
    final before = offsetAt(asUtc.subtract(day));
    final after = offsetAt(asUtc.add(day));
    for (final offset in [before, after]) {
      final instant = asUtc.subtract(offset);
      if (offsetAt(instant) == offset) return instant;
    }
    return asUtc.subtract(before);
  }
}

/// The time zone that the phone is set to right now.
final class DeviceTimeZone extends LocalTimeZone {
  const new();

  @override
  Duration offsetAt(DateTime utc) => utc.toLocal().timeZoneOffset;
}
