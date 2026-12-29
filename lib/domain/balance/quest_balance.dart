import 'package:night_inn/domain/quest/quest.dart';

/// What daily quests pay, in coins. All of them together stay well below a good
/// night, which pays about 60 to 130.
abstract final class QuestBalance {
  static int reward(QuestKind kind) => switch (kind) {
    QuestKind.openInnOnTime ||
    QuestKind.sleepWithoutSlips ||
    QuestKind.sleepMinutes => 12,
    QuestKind.placeDecoration || QuestKind.readGuestStory => 6,
    // Less than mending what even the first monster breaks, so that letting
    // monsters in never pays.
    QuestKind.repairDamage => 5,
  };

  /// How many quests for the daytime there are, besides the one for the night.
  static const daytimeQuests = 2;

  /// The share of the planned sleep that a quest asks for, in percent.
  static const sleepShare = 90;
}
