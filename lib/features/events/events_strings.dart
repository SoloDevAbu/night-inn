import 'package:night_inn/domain/event/seasonal_event.dart';
import 'package:night_inn/features/events/event_calendar.dart';

/// What the festival screen says. The festivals themselves are in
/// assets/content/events/events.json.
abstract final class EventsStrings {
  static const title = 'Festivals';
  static const loading = 'Unrolling the bunting...';
  static const failed = 'The festival calendar fell behind the desk.';
  static const tryAgain = 'Try again';

  static const quiet = 'A quiet time';
  static const quietStory =
      'No festival is on right now. The innkeeper is untangling the lights for '
      'the next one.';
  static const howItWorks =
      'Festival guests come after nights when you sleep on time. Whatever you '
      'buy or whoever you meet stays with your inn.';
  static const ahead = 'Coming up';

  static String until(SeasonalEvent event) => 'Until ${day(event.lastDay)}';
  static String dates(SeasonalEvent event) =>
      '${day(event.firstDay)} to ${day(event.lastDay)}';
  static String startsIn(int days) => days == 1 ? 'Tomorrow' : 'In $days days';

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static String day(MonthDay day) => '${day.day} ${_months[day.month - 1]}';

  /// Tells screen reader users why the inn looks different.
  static String dressedUp(Festival festival) =>
      'It is dressed up for ${festival.name}.';
}
