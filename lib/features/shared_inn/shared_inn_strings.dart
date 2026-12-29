import 'package:night_inn/features/shared_inn/shared_inn_server.dart';
import 'package:night_inn/features/shared_inn/shared_payments.dart';

abstract final class SharedInnStrings {
  static const title = 'Shared inn';
  static String coins(int coins) => coins == 1 ? '1 coin' : '$coins coins';

  // Without one.
  static const introTitle = 'An inn for two';
  static const intro =
      'Run a second inn together with one friend. You both build it, from one '
      'purse, and the nights of both of you count for it. Your own inn stays '
      'as it is.';
  static const open = 'Open a shared inn';
  static const openTitle = 'Name your shared inn';
  static const openDetail = 'Your partner will see this name.';
  static const nameLabel = 'Name of the inn';
  static const nameHint = 'The Two Pillows';
  static const openConfirm = 'Open it';

  /// What a partner can find out. Shown before anything is shared.
  static const privacy =
      'Your partner sees your name and what your nights do here: coins after '
      'good ones, damage after bad ones. So they can guess how you slept, and '
      'about when your phone told us. They never see your sleep times, your '
      'apps or recordings.';

  // Invitations.
  static String invitedBy(String name) => '$name asks you to run an inn';
  static const look = 'Tap to answer';
  static String joinTitle(String name) => 'Run an inn with $name?';
  static const moveIn =
      'The shared inn that you have now moves in with it: the better one of '
      'each room, all coins and all decorations.';
  static String leaveFirst(String partner) =>
      'You run an inn with $partner now. Leave that one first, and then answer '
      'here. The invitation stays.';
  static const join = 'Yes, together';
  static const decline = 'No, thanks';
  static const later = 'Not now';
  static String joined(String name) => 'Welcome! You and $name are partners.';
  static String joinResult(JoinResult result, String name) => switch (result) {
    JoinResult.joined => joined(name),
    JoinResult.gone => '$name took the invitation back.',
    JoinResult.hasPartner => 'Leave the inn that you share now first.',
  };

  static const alone = 'It needs a partner. Ask one of your friends.';
  static const invite = 'Ask a friend';
  static const inviteTitle = 'Who joins you?';
  static const nobody = 'You have no friends here yet. Add one first.';
  static const friends = 'Open Friends';
  static String inviteConfirmTitle(String name) => 'Ask $name?';
  static const inviteConfirm = 'Ask';
  static String waiting(String name) =>
      'Waiting for $name. Tell them to look under Shared inn.';
  static const uninvite = 'Take it back';
  static String inviteResult(InviteResult result, String name) =>
      switch (result) {
        InviteResult.invited => 'Asked. Tell $name to look under Shared inn.',
        InviteResult.notFriends => 'You two are not friends any more.',
        InviteResult.noInn => 'Open a shared inn first.',
        InviteResult.full => 'You have a partner already.',
        InviteResult.tooManyTries =>
          'That was a lot of asking. Try again tomorrow.',
      };

  // The inn.
  static String partner(String name) => 'You and $name';
  static const build = 'Build';
  static const earnHint =
      'The purse of both of you. Good nights of either one fill it, and you '
      'can put in coins of your own.';

  static const give = 'Put in coins';
  static const giveTitle = 'Fill the purse';
  static String giveDetail(int own) =>
      'You have ${coins(own)}. What is in the purse belongs to both of you.';
  static String giveResult(GiveResult result, int amount) => switch (result) {
    GiveResult.given => '${coins(amount)} went into the purse.',
    GiveResult.onTheWay =>
      'The coins are on their way. They arrive once there is a connection.',
    GiveResult.notEnoughCoins => 'You do not have that many coins.',
    GiveResult.noInn => 'There is no shared inn. You have your coins back.',
  };

  static const leave = 'Leave';
  static String leaveTitle(String name) => 'Stop running it with $name?';
  static const leaveDetail =
      'Nobody loses the inn. You each keep one with the same rooms and '
      'decorations, and half of the coins.';
  static const left = 'You each have your own now.';
}
