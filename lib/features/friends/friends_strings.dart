import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/domain/friends/gift.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/friends/friends_server.dart';
import 'package:night_inn/features/friends/gift_exchange.dart';

abstract final class FriendsStrings {
  static const title = 'Friends';
  static const loading = 'Looking down the road...';
  static const tryAgain = 'Try again';
  static const cancel = 'Not now';
  static const save = 'Save';
  static String coins(int coins) => coins == 1 ? '1 coin' : '$coins coins';

  static const noServer =
      'This version keeps your inn on this phone only, so friends cannot '
      'visit it.';
  static const noAccount =
      'Friends need a connection the first time. If you signed out, sign in '
      'again under Account.';
  static const unfinished =
      'First choose which inn to keep. That is waiting under Account.';
  static const account = 'Open Account';
  static const guestHint =
      'Your friends would be gone with this phone. Add your email to keep '
      'them.';

  static String problem(BackendProblem problem) => switch (problem) {
    BackendProblem.unreachable =>
      'The road to your friends is dark. Check your connection.',
    BackendProblem.tooMany => 'That was a bit fast. Try again in a minute.',
    BackendProblem.signedOut => 'You were signed out. Look under Account.',
    _ => 'That did not work. Try again later, or update Night Inn.',
  };

  // The list.
  static const waiting = 'At your door';
  static const friends = 'Your friends';
  static const nobody =
      'Nobody yet. Swap codes with a friend, and you can visit each other.';
  static const noInn = 'Still building their inn';
  static const someone = 'A friend';
  static String gift(GiftKind kind) => switch (kind) {
    GiftKind.present => 'A parcel with a bow',
    GiftKind.guest => 'Someone with a suitcase',
    GiftKind.prank => 'A parcel that giggles',
    GiftKind.repair => 'Someone with a toolbox',
  };
  static String from(String name) => 'From $name';

  static const codeTitle = 'Your friend code';
  static const codeDetail =
      'Whoever types it in becomes your friend. Only give it to people you '
      'know.';

  /// In two halves, which are easier to read out.
  static String code(String code) =>
      code.length == 8 ? '${code.substring(0, 4)}-${code.substring(4)}' : code;

  /// Letter by letter for a screen reader.
  static String spokenCode(String title, String code) =>
      '$title: ${code.split('').join(' ')}';
  static String codeDays(int days) =>
      days <= 1 ? 'Works for 1 more day' : 'Works for $days more days';
  static const copy = 'Copy';
  static const copied = 'Copied. Send it to a friend.';
  static const newCode = 'New code';
  static const newCodeTitle = 'Get a new code?';
  static const newCodeDetail =
      'The old one stops working. The friends you have will stay.';

  static const addTitle = 'Add a friend';
  static const addField = "Your friend's code";
  static const add = 'Add friend';
  static const codeTooShort = 'A code has 8 letters and digits.';
  static String result(AddResult result) => switch (result) {
    AddResult.added => 'You have a new friend. Go and say boo!',
    AddResult.alreadyFriends => 'You two are friends already.',
    AddResult.ownCode => 'That is your own code. Send it to a friend.',
    AddResult.unknownCode => 'No inn has this code, or it is too old.',
    AddResult.blocked =>
      'You blocked this person. Unblock them first, at the end of this screen.',
    AddResult.full => 'Your road is full. An inn has room for 30 friends.',
    AddResult.friendFull => 'Their inn has no room for more friends.',
    AddResult.tooManyTries => 'That was a lot of codes. Try again tomorrow.',
  };

  static const you = 'You';
  static const yourName = 'Your name';
  static const nameTitle = 'What do friends call you?';
  static const nameDetail =
      'Friends see this name and the name of your inn. Leave out your full '
      'name.';
  static const nameHint = 'Innkeeper';
  static const nameEmpty = 'Please type a name.';

  static const blockedTitle = 'Blocked people';
  static const nobodyBlocked = 'You have not blocked anyone.';
  static const unblock = 'Tap to unblock';
  static String unblockTitle(String name) => 'Unblock $name?';
  static const unblockDetail =
      'You do not become friends again, but either of you can add the other.';
  static const unblockConfirm = 'Unblock';

  static const pastTitle = 'People from before';
  static const pastHint = 'Block or report someone who is gone';
  static const pastAbout =
      'Friends and group members of the last 30 days who are not there any '
      'more, by the names they had. They see you in their list as well.';
  static const nobodyPast = 'Nobody has gone lately.';
  static const pastDetail =
      'You two are not friends or in a group together any more.';

  static const rulesTitle = 'House rules';
  static const rulesIntro =
      'Other people see your name, and the names of your inn, your shared inn '
      'and the groups you start. So that everyone sleeps well:';
  static const rules = [
    'No hateful, sexual, threatening or insulting names.',
    'Do not pretend to be someone else.',
    'Give away nothing private about anyone.',
    'Do not bother people. If someone wants no contact, leave them alone.',
  ];
  static const rulesEnd =
      'You can block and report anyone you meet here. We look at reports, '
      'change bad names, and delete the accounts of people who keep breaking '
      'the rules.';
  static const rulesYes = 'I agree';

  // Visiting.
  static const notAFriend = 'You two are not friends any more.';
  static const innMissing =
      'There is only a sign so far: "Inn coming soon". Come back later.';
  static String look(FriendInn visit) => [
    '${visit.inn.name}.',
    switch (visit.guestIds.length) {
      0 => 'No guests are staying.',
      1 => '1 guest is staying.',
      final guests => '$guests guests are staying.',
    },
    for (final area in visit.inn.areas.values)
      if (area.look != DamageLook.none)
        '${_capital(the(area.id))}: ${damage(area.look)}.',
  ].join(' ');
  static String the(AreaId area) => switch (area) {
    AreaId.lobby => 'the lobby',
    AreaId.bedrooms => 'the bedrooms',
    AreaId.kitchen => 'the kitchen',
    AreaId.garden => 'the garden',
    AreaId.tower => 'the tower',
    AreaId.basement => 'the basement',
  };
  static String areaName(AreaId area) =>
      _capital(the(area).substring('the '.length));
  static String damage(DamageLook look) => switch (look) {
    DamageLook.none => 'as good as new',
    DamageLook.scuffed => 'a little scuffed',
    DamageLook.broken => 'damaged',
    DamageLook.wrecked => 'badly wrecked',
  };
  static String send(GiftKind kind) => switch (kind) {
    GiftKind.present => 'Present',
    GiftKind.guest => 'Send a guest',
    GiftKind.prank => 'Prank',
    GiftKind.repair => 'Help repair',
  };
  static const sentHint =
      'Gray ones are on their way. You can send one of each a day, once the '
      'last one is opened.';
  static const more = 'More';
  static const remove = 'Remove friend';
  static String removeTitle(String name) => 'Remove $name?';
  static const removeDetail =
      'You cannot visit each other any more, and gifts that are not opened yet '
      'are gone. You also get a new friend code. If you run an inn together, '
      'you each keep one.';
  static const block = 'Block';
  static String blockTitle(String name) => 'Block $name?';
  static const blockDetail =
      'They cannot add you again, and nobody tells them. If you run an inn '
      'together, you each keep one. You leave the challenge groups that you '
      'are both in.';
  static const report = 'Report and block';
  static const reportTitle = 'What is wrong?';
  static const reportDetail =
      'We get to see their name, the names of their inn and of what you share, '
      'and your reason. They are also blocked. You leave the challenge groups '
      'that you are both in.';
  static String reason(ReportReason reason) => switch (reason) {
    ReportReason.name => 'A bad name',
    ReportReason.harassment => 'They bother me',
    ReportReason.other => 'Something else',
  };
  static const removed = 'Removed.';
  static const blocked = 'Blocked.';
  static const reported = 'Thank you. They are blocked, and we will look.';

  // Sending.
  static String sendTitle(GiftKind kind) => switch (kind) {
    GiftKind.present => 'Choose a present',
    GiftKind.guest => 'Who should visit?',
    GiftKind.prank => 'Pick a prankster',
    GiftKind.repair => 'Where to help?',
  };
  static String sendDetail(GiftKind kind) => switch (kind) {
    GiftKind.present => 'You pay for it, and they keep it.',
    GiftKind.guest =>
      'Guests you have met can visit your friend too. You keep yours. The '
          'rarest only come to those who sleep well.',
    GiftKind.prank => 'They make a scene, but never break anything.',
    GiftKind.repair => 'Helping is free, and mends a part of the damage.',
  };
  static String nothing(GiftKind kind) => switch (kind) {
    GiftKind.guest => 'Nobody you have met can go there yet.',
    GiftKind.repair => 'Nothing is broken. How nice.',
    _ => 'There is nothing to send right now.',
  };
  static String missing(int coins) =>
      'You need ${FriendsStrings.coins(coins)} more';
  static String confirm(GiftKind kind, String name, int price) =>
      switch (kind) {
        GiftKind.present => 'Send to $name for ${coins(price)}?',
        GiftKind.guest || GiftKind.prank => 'Send on the way to $name?',
        GiftKind.repair => 'Grab a hammer and help $name?',
      };
  static const sendNow = 'Send';
  static const help = 'Help';
  static String sent(SendResult result) => switch (result) {
    SendResult.sent => 'On the way!',
    SendResult.alreadySent => 'The last one is still on the way.',
    SendResult.notEnoughCoins => 'You do not have enough coins.',
    SendResult.refused =>
      'The parcel came back. Perhaps you are not friends any more.',
    SendResult.signedOut => problem(BackendProblem.signedOut),
    SendResult.noConnection => problem(BackendProblem.unreachable),
  };

  static String monster(MonsterKind monster) => switch (monster) {
    MonsterKind.scrollGoblin => 'Scroll Goblin',
    MonsterKind.pingImp => 'Ping Imp',
    MonsterKind.glareMoth => 'Glare Moth',
    MonsterKind.doomWisp => 'Doom Wisp',
    MonsterKind.tabHydra => 'Tab Hydra',
  };
  static String trick(MonsterKind monster) => switch (monster) {
    MonsterKind.scrollGoblin => 'Unrolls all the toilet paper',
    MonsterKind.pingImp => 'Rings the desk bell and hides',
    MonsterKind.glareMoth => 'Flashes a lamp in Morse code',
    MonsterKind.doomWisp => 'Reads bad news to the houseplants',
    MonsterKind.tabHydra => 'Opens every door at once',
  };

  // Opening.
  static String opened(GiftContent content) => switch (content) {
    PresentInside(:final item) => item.name,
    GuestInside(:final profile) => profile.guest.name,
    PrankInside(:final monster) => '${FriendsStrings.monster(monster)}!',
    RepairInside() => 'A helping hand',
    OnlyCoinsInside() => 'Just missed them',
  };
  static String openedDetail(GiftContent content, String name) =>
      switch (content) {
        PresentInside() =>
          'A present from $name. It waits in storage, under Decorate.',
        GuestInside() => 'Sent by $name, and now in your guest book.',
        PrankInside(monster: MonsterKind.scrollGoblin) =>
          'It unrolled all the toilet paper, bowed and left. $name says boo.',
        PrankInside(monster: MonsterKind.pingImp) =>
          'It rang the desk bell forty times and hid in a vase. $name says '
              'boo.',
        PrankInside(monster: MonsterKind.glareMoth) =>
          'It flashed the lamp in Morse code. It spelled "boo", and it came '
              'from $name.',
        PrankInside(monster: MonsterKind.doomWisp) =>
          'It read bad news to the houseplants. They did not care. $name says '
              'boo.',
        PrankInside(monster: MonsterKind.tabHydra) =>
          'It opened every door at once and forgot why. $name says boo.',
        RepairInside(:final area) =>
          '$name came by with a hammer and worked on ${the(area)}.',
        OnlyCoinsInside() =>
          '$name sent something that your inn has no room for yet.',
      };
  static String coinsInside(GiftContent content, int coins) =>
      switch (content) {
        PrankInside() => 'It dropped ${FriendsStrings.coins(coins)}',
        GuestInside() => 'Paid ${FriendsStrings.coins(coins)}',
        _ => 'Left ${FriendsStrings.coins(coins)}',
      };
  static const stuck = 'The knot is stuck. Nothing is lost.';
  static const lovely = 'Lovely';

  // In the morning.
  static String morning(int gifts) => gifts == 1
      ? 'A friend left something at your door.'
      : 'Friends left $gifts things at your door.';
  static const morningOpen = 'Have a look';

  static String _capital(String text) =>
      text[0].toUpperCase() + text.substring(1);
}
