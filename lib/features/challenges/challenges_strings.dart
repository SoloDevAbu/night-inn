import 'dart:math';

import 'package:night_inn/domain/balance/challenge_balance.dart';
import 'package:night_inn/domain/challenge/challenge.dart';
import 'package:night_inn/features/challenges/challenges_server.dart';
import 'package:night_inn/features/friends/friends.dart';

abstract final class ChallengesStrings {
  static const title = 'Challenges';

  // The list.
  static const none =
      'You are in no group yet. Start one, or type in the code of a friend. '
      'Every week you sleep towards one goal together.';
  static String members(int count) =>
      count == 1 ? 'Only you so far' : '$count sleepers';
  static const start = 'Start a group';
  static const startTitle = 'Name your group';
  static const startDetail =
      'Everyone in the group sees this name. Leave out full names.';
  static const startLabel = 'Name of the group';
  static const startHint = 'Night Owls';
  static const startConfirm = 'Start';
  static const joinTitle = 'Join a group';
  static const joinLabel = 'The code of the group';
  static const join = 'Join';
  static const privacy =
      'Everyone in a group sees your name and how many nights of the week '
      'count, but no times. The number goes up when your phone sends a night, '
      'usually in the morning.';
  static String result(GroupResult result) => switch (result) {
    GroupResult.created => 'Your group is open. Hand out its code!',
    GroupResult.joined => 'You are in. Sleep well, all of you!',
    GroupResult.alreadyIn => 'You are in this group already.',
    GroupResult.unknownCode => 'No group has this code, or it is too old.',
    GroupResult.blocked =>
      'Someone you blocked is in this group, so you cannot join it.',
    GroupResult.full => 'This group is full. It has room for 8.',
    GroupResult.tooManyGroups =>
      'You are in 3 groups, and that is the most. Leave one first.',
    GroupResult.tooManyTries => 'That was a lot at once. Try again tomorrow.',
  };

  // A group.
  static const gone = 'You are not in this group any more.';
  static const alone =
      'A challenge takes two. Hand out the code below, and it starts as soon '
      'as somebody joins.';
  static const waiting = 'The next challenge is on its way. Look again soon.';
  static const thisWeek = 'This week';
  static const lastWeek = 'Last week';
  static String goal(ChallengeKind kind, int target) => switch (kind) {
    ChallengeKind.goodNights => 'Sleep $target good nights together',
    ChallengeKind.onTimeNights =>
      'Open the inn on time, $target nights together',
    ChallengeKind.calmNights =>
      '$target calm nights together: no blocked app opened, and less than '
          '${ChallengeBalance.restlessTime.inMinutes} minutes in unlocked ones',
  };
  static String progress(Challenge challenge) {
    final Challenge(:total, :target, :isWon) = challenge;
    // After a win, somebody may have left with their nights.
    return '${isWon ? max(total, target) : total} of $target nights';
  }

  static String nights(int nights) => switch (nights) {
    0 => 'No night yet',
    1 => '1 night',
    _ => '$nights nights',
  };
  static const you = 'You';
  static const stillOpen =
      'The last nights can still arrive, for a day or two after Sunday.';
  static const lost =
      'Not quite. The inn was cozy all the same, and every week is a new try.';
  static const won = 'You did it!';
  static const noPart = 'Add a night of your own to share the reward.';
  static const missed = 'You did it, though none of the nights was yours.';
  static String collect(int coins) => 'Collect ${FriendsStrings.coins(coins)}';
  static String collected(int coins) =>
      '${FriendsStrings.coins(coins)} for you. Well slept!';
  static const isCollected = 'You have your reward.';
  static const enoughCollected =
      'You have collected 3 rewards for this week, and that is the most.';
  static const rewardWaits = 'You did it! Your reward is waiting.';
  static const lastRewardWaits =
      'You did it last week! Your reward is waiting.';

  static const membersTitle = 'In this group';
  static const codeTitle = 'The code of this group';
  static const codeDetail =
      'Whoever types it in joins the group. Only give it to people you know.';
  static const newCodeDetail =
      'The old one stops working. Everyone who is in the group stays.';
  static const leave = 'Leave group';
  static String leaveTitle(String name) => 'Leave $name?';
  static const leaveDetail =
      'Your nights of this week leave with you. You can come back with a code.';
  static const left = 'You left the group.';
}
