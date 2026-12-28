import 'dart:math';

import 'package:night_inn/domain/core/utc.dart';
import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/time/local_date.dart';

/// What a quest asks for. None of these rewards staying up. Stored by name, so
/// do not rename.
enum QuestKind {
  openInnOnTime,
  sleepWithoutSlips,
  sleepMinutes,
  repairDamage,
  placeDecoration,
  readGuestStory,
}

/// One quest on one day.
final class DailyQuest extends Value {
  new({
    required this.id,
    required this.date,
    required this.kind,
    required this.target,
    required this.reward,
    this.progress = 0,
    DateTime? claimedAt,
  }) : claimedAt = claimedAt == null ? null : requireUtc(claimedAt, 'at') {
    if (target < 1) throw ArgumentError.value(target, 'target');
    RangeError.checkNotNegative(reward, 'reward');
    RangeError.checkValueInInterval(progress, 0, target, 'progress');
    if (claimedAt != null && !isComplete) {
      throw ArgumentError('Only a complete quest can be claimed');
    }
  }

  final String id;
  final LocalDate date;
  final QuestKind kind;
  final int target;

  /// In coins.
  final int reward;
  final int progress;
  final DateTime? claimedAt;

  bool get isComplete => progress == target;
  bool get isClaimed => claimedAt != null;

  /// Adds progress, up to the target.
  DailyQuest advance(int amount) => _copy(
    progress: min(
      target,
      progress + RangeError.checkNotNegative(amount, 'amount'),
    ),
  );

  /// Returns null when the quest is not complete or was claimed before, so its
  /// reward is paid once.
  DailyQuest? claim(DateTime at) =>
      isComplete && !isClaimed ? _copy(claimedAt: at) : null;

  DailyQuest _copy({int? progress, DateTime? claimedAt}) => DailyQuest(
    id: id,
    date: date,
    kind: kind,
    target: target,
    reward: reward,
    progress: progress ?? this.progress,
    claimedAt: claimedAt ?? this.claimedAt,
  );

  @override
  List<Object?> get props => [
    id,
    date,
    kind,
    target,
    reward,
    progress,
    claimedAt,
  ];
}
