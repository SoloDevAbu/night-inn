import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/event/seasonal_event.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/time/local_date.dart';

/// What the building, decorating and shop screens say. The decorations are in
/// assets/content/items/decorations.json.
abstract final class EconomyStrings {
  static const loading = 'Looking for the toolbox...';
  static const failed = 'The toolbox is stuck. Your inn and coins are safe.';
  static const tryAgain = 'Try again';

  static String coins(int coins) => coins == 1 ? '1 coin' : '$coins coins';
  static String missing(int coins) =>
      'You need ${EconomyStrings.coins(coins)} more.';

  static String areaName(AreaId area) => switch (area) {
    AreaId.lobby => 'Lobby',
    AreaId.bedrooms => 'Bedrooms',
    AreaId.kitchen => 'Kitchen',
    AreaId.garden => 'Garden',
    AreaId.tower => 'Tower',
    AreaId.basement => 'Secret basement',
  };

  static String _the(AreaId area) => 'the ${areaName(area).toLowerCase()}';

  // Building.
  static const buildAction = 'Build';
  static const buildTitle = 'Build and repair';
  static const earnHint = 'Every night pays coins. Good ones pay the most.';
  static const history = 'Coin history';
  static String level(int level) => 'Level $level of ${Area.maxLevel}';
  static const condition = 'Condition';
  static String repair(int cost) => 'Repair for ${coins(cost)}';
  static String repairPart(int cost) => 'Repair a part for ${coins(cost)}';
  static const repairFree =
      'After a good night your staff mend the worst room for free.';
  static String repaired(AreaId area) => switch (area) {
    AreaId.bedrooms => 'The bedrooms are as good as new.',
    _ => '${_capital(_the(area))} is as good as new.',
  };
  static const repairedPart = 'That looks better already.';
  static String upgrade(int price) => 'Upgrade for ${coins(price)}';
  static String upgradeTitle(AreaId area) => 'Upgrade ${_the(area)}?';
  static String upgradeDetail(int level) =>
      'Level $level pays one more coin after every good night. Repairs here '
      'will cost a little more.';
  static String upgraded(AreaId area, int level) =>
      '${areaName(area)}: level $level!';
  static const finest = 'As fine as it gets.';
  static String decorateArea(AreaId area) => 'Decorate ${_the(area)}';

  static String areaTeaser(AreaId area) => switch (area) {
    AreaId.lobby || AreaId.bedrooms => '',
    AreaId.kitchen => 'Cold stove, dusty pots, and guests who like soup.',
    AreaId.garden => 'Behind the kitchen the weeds have formed a club.',
    AreaId.tower => 'Somebody keeps asking for a room closer to the moon.',
    AreaId.basement =>
      'Something is knocking under the lobby rug. Three knocks, a pause, and '
          'a polite cough.',
  };
  static const secretTitle = '???';
  static String openAfter(AreaId first) =>
      'Open ${_the(first)} first. That is the only way in.';
  static String open(int price) => 'Open for ${coins(price)}';
  static String look(int price) => 'Lift the rug for ${coins(price)}';
  static String openTitle(AreaId area) => switch (area) {
    AreaId.basement => 'Lift the rug?',
    _ => 'Open ${_the(area)}?',
  };
  static String openDetail(AreaId area) => switch (area) {
    AreaId.basement => 'Whoever is down there has very good manners.',
    _ => 'New guests may come for it, and you can decorate it.',
  };
  static String openedTitle(AreaId area) => switch (area) {
    AreaId.basement => 'A secret basement!',
    _ => '${_capital(_the(area))} is open!',
  };
  static String opened(AreaId area) => switch (area) {
    AreaId.lobby || AreaId.bedrooms => '',
    AreaId.kitchen =>
      "The stove coughed twice and lit itself. Supper is at whenever o'clock.",
    AreaId.garden =>
      'The gate creaks a tune, and the weeds have agreed to share.',
    AreaId.tower => 'So high up that the moon can look in and say good night.',
    AreaId.basement =>
      'A boiler hums a lullaby down here. The knocking was only the pipes. '
          'Probably.',
  };
  static const lovely = 'Lovely';
  static const cancel = 'Not now';
  static const changed = 'The inn has changed. Nothing was paid.';
  static const noAnswer =
      'No answer. Check your connection, then look what has changed.';

  // Coin history.
  static const historyEmpty =
      'No coins yet. Sleep on time and the first guests will pay.';
  static String reason(CoinReason reason) => switch (reason) {
    CoinReason.night => 'A night at the inn',
    CoinReason.quest => 'Quest',
    CoinReason.gift => 'Gift',
    CoinReason.repair => 'Repairs',
    CoinReason.upgrade => 'Upgrade',
    CoinReason.area => 'New area',
    CoinReason.decoration => 'Decoration',
    CoinReason.restored => 'Brought back',
  };
  static String amount(int amount) => amount > 0 ? '+$amount' : '$amount';

  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  static String date(LocalDate date) =>
      '${date.day} ${_months[date.month - 1]} ${date.year}';

  // Decorating.
  static const decorateTitle = 'Decorate';
  static const nextRoom = 'Next room';
  static const previousRoom = 'Previous room';
  static const shop = 'Decoration shop';
  static const inRoom = 'In this room';
  static const inStorage = 'In storage';
  static const nothingOwned =
      'You have no decorations yet. The shop has some lovely ones.';
  static const move = 'Tap to move';
  static const place = 'Tap to place';
  static String elsewhere(String areas) => 'Goes in $areas';
  static const placeHint = 'Drag it, or use the arrows.';
  static const inTheWay = 'Something is in the way here.';
  static const putHere = 'Put it here';
  static const store = 'Put in storage';
  static const left = 'Move left';
  static const right = 'Move right';
  static const up = 'Move up';
  static const down = 'Move down';

  static String roomLook(Area area, List<String> decorations) => [
    '${areaName(area.id)}, level ${area.level}.',
    if (area.damage > 0) 'It is damaged.',
    if (decorations.isEmpty)
      'No decorations.'
    else
      'Decorations: ${decorations.join(', ')}.',
  ].join(' ');
  static String closedLook(AreaId area) => '${areaName(area)}, still closed.';

  static String spot(int column, int row) => 'Column $column, row $row';

  // Shop.
  static String fitsIn(AreaId area) => 'For ${_the(area)}';
  static String festival(SeasonalEvent event) =>
      '${event.name}, until ${event.lastDay.day} '
      '${_months[event.lastDay.month - 1]}';
  static const festivalItems = 'Festival decorations';
  static const otherRooms = 'For other rooms';
  static String owned(int count) => 'You have $count';
  static String areas(Iterable<AreaId> areas) {
    final names = [for (final area in areas) _the(area)];
    if (names.length == 1) return names.single;
    return '${names.take(names.length - 1).join(', ')} or ${names.last}';
  }

  static String openFirst(Iterable<AreaId> areas) =>
      'Open ${EconomyStrings.areas(areas)} first.';
  static String buy(int price) => 'Buy for ${coins(price)}';

  static String _capital(String text) =>
      text[0].toUpperCase() + text.substring(1);
}
