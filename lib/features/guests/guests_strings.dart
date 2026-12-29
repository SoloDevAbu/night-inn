import 'package:night_inn/domain/event/seasonal_event.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/time/local_date.dart';

/// What the guest book says. The guests themselves are in
/// assets/content/guests/guests.json.
abstract final class GuestsStrings {
  static const title = 'Guest book';
  static const loading = 'Finding the right page...';
  static const failed = 'The guest book is stuck shut. Nobody is lost.';
  static const tryAgain = 'Try again';
  static const noSuchGuest = 'Nobody by that name has a page in this book.';

  static String met(int met, int all) => '$met of $all guests met';
  static const progress = 'Guests met';
  static const empty = 'Sleep on time and your first guest will sign in.';

  static String rarity(Rarity rarity) => switch (rarity) {
    Rarity.common => 'Common',
    Rarity.uncommon => 'Uncommon',
    Rarity.rare => 'Rare',
    Rarity.epic => 'Epic',
    Rarity.legendary => 'Legendary',
  };

  /// Words for screen readers, which would read 3/12 as a fraction.
  static String rarityHeading(Rarity rarity, int met, int all) =>
      '${GuestsStrings.rarity(rarity)}, ${GuestsStrings.met(met, all)}';

  static String count(int met, int all) => '$met/$all';

  static const unknownName = '???';
  static const unknownTitle = 'Not met yet';
  static const unknownLook = 'The outline of a guest you have not met yet';
  static String unknownTile(Rarity rarity) =>
      'Guest not met yet, ${GuestsStrings.rarity(rarity)}';

  static String needsArea(AreaId area) => switch (area) {
    AreaId.lobby => 'Will only stay near the lobby.',
    AreaId.bedrooms => 'Will only stay near the bedrooms.',
    AreaId.kitchen => 'Waiting for your inn to open a kitchen.',
    AreaId.garden => 'Waiting for your inn to open a garden.',
    AreaId.tower => 'Waiting for your inn to open a tower.',
    // The basement is a secret until the user finds it.
    AreaId.basement => 'Waiting for a part of the inn you have not found.',
  };

  static String howToMeet(Rarity rarity) => switch (rarity) {
    Rarity.common ||
    Rarity.uncommon => 'Sleep on time and they may turn up any morning.',
    Rarity.rare || Rarity.epic || Rarity.legendary =>
      'Seldom seen. The longer your streak, the better your chances.',
  };

  static String comesTo(SeasonalEvent event) =>
      'Only comes for ${event.name}, ${_day(event.firstDay)} to '
      '${_day(event.lastDay)}. Sleep on time then and they may turn up.';
  static String festivalGuests(int met, int all) =>
      'Festival guests ${count(met, all)}';

  static const firstVisit = 'First visit';
  static const lastVisit = 'Last visit';
  static const visits = 'Visits';

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static String _day(MonthDay day) => '${day.day} ${_months[day.month - 1]}';
  static String date(LocalDate date) =>
      '${date.day} ${_months[date.month - 1]} ${date.year}';
}
