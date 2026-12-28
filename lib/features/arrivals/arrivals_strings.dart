abstract final class ArrivalsStrings {
  static const title = 'At the front desk';

  static String guest(String rarity, {required bool isNew}) =>
      isNew ? '$rarity, first visit' : '$rarity, back again';

  /// If the pages about the guests cannot be read.
  static String arrived(int guests) =>
      guests == 1 ? '1 guest checked in.' : '$guests guests checked in.';

  static const nobody =
      'Nobody checked in last night. The lamp stays on for them.';
  static String coins(int coins) => coins == 1 ? '1 coin' : '$coins coins';
  static const notCounted =
      'This night had been paid for already. Your inn is just as you left it.';

  static const soon = 'Someone is at the door...';
  static String opensAt(String time) =>
      'It is still early. The front desk opens at $time.';
  static const failed =
      'The front door is stuck, so nobody could check in. They are happy to '
      'wait.';
  static const tryAgain = 'Try the door again';
}
