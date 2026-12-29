import 'package:night_inn/domain/quest/quest.dart';

/// What the quest screen says. The quests themselves are in
/// assets/content/quests/quests.json.
abstract final class QuestsStrings {
  static const title = 'Quests';
  static const loading = 'Unrolling the list...';
  static const failed =
      'The list is stuck in the drawer. Your quests are safe.';
  static const tryAgain = 'Try again';

  // Before there is a bedtime.
  static const noBedtime =
      'A new list goes up every morning. Tell me when you sleep first, so '
      'that I know when that is.';
  static const chooseBedtime = 'Choose bedtimes';

  // The day.
  static const today = 'Today';
  static const tonight = 'For tonight';
  static const waiting = 'Waiting for you';
  static String until(String time) =>
      'Time for these until $time. A new list goes up in the morning.';
  static const newInn =
      'Nothing for the daytime yet. Once guests have come, there is more to '
      'do.';
  static const allDone = 'All done for today. Put your feet up.';
  static const resting =
      'The list is asleep, and so should you be. Whatever you finished keeps '
      'its reward until the morning.';
  static const countsWhenGood = 'It counts in the morning, after a good night.';
  static const keeps =
      'Rewards wait here for a week, so there is no hurry. No quest ever asks '
      'you to stay up.';

  // One quest.
  /// If an app update has removed the text of a quest.
  static const unnamed = 'A small favor';
  static String goal(QuestKind kind, int target) => switch (kind) {
    QuestKind.openInnOnTime => 'Open the inn on time',
    QuestKind.sleepWithoutSlips => 'Open no blocked app all night',
    QuestKind.sleepMinutes => throw ArgumentError.value(kind, 'kind'),
    QuestKind.repairDamage => 'Repair a room of your own inn',
    QuestKind.placeDecoration =>
      target == 1
          ? 'Place or move a decoration in your own inn'
          : 'Place or move $target decorations in your own inn',
    QuestKind.readGuestStory =>
      target == 1
          ? 'Read the page of a guest you have met'
          : 'Read the pages of $target guests you have met',
  };
  static const sleepAsPlanned = 'Sleep almost as long as planned';
  static String sleepFor(String duration) => 'Sleep for $duration';
  static String progress(int done, int target) => '$done of $target';
  static String reward(int coins) => 'Reward: ${_coins(coins)}';
  static String collect(int coins) => 'Collect ${_coins(coins)}';
  static String collected(int coins) => '${_coins(coins)} for you. Well done!';
  static const isCollected = 'Done, and paid.';
  static String goTo(QuestKind kind) => switch (kind) {
    QuestKind.repairDamage => 'To the toolbox',
    QuestKind.placeDecoration => 'To the rooms',
    QuestKind.readGuestStory => 'To the guest book',
    QuestKind.openInnOnTime ||
    QuestKind.sleepWithoutSlips ||
    QuestKind.sleepMinutes => 'To tonight',
  };
  static String _coins(int coins) => coins == 1 ? '1 coin' : '$coins coins';

  static const morning = 'Quest done';
}
