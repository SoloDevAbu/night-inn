import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/features/morning/sleep_stats.dart';
import 'package:night_inn/features/morning/story_server.dart';

import '../guests/support.dart';

SleepStats statsOf(
  NightGrade grade, {
  int minutesLate = 0,
  int slips = 0,
  int streak = 0,
}) => SleepStats(
  grade: grade,
  minutesAsleep: 480,
  minutesPlanned: 480,
  minutesLate: minutesLate,
  slips: slips,
  streak: streak,
);

/// Writes [story], or nothing if it is null.
class FakeStoryServer implements StoryServer {
  String? story = 'The kettle says hello.';

  /// What was asked for, in order.
  final List<SleepStats> requests = [];

  /// Set to keep requests waiting until it completes.
  Completer<void>? gate;

  final List<String> reports = [];
  bool canReport = true;

  @override
  Future<bool> report(String story) async {
    reports.add(story);
    return canReport;
  }

  @override
  Future<String?> write(SleepStats stats) async {
    requests.add(stats);
    await gate?.future;
    return story;
  }
}

extension MorningContainer on ProviderContainer {
  /// Saves [night] and pays it out.
  Future<void> finish(Night night) async {
    await read(nightRepositoryProvider).open(night);
    await read(gameRepositoryProvider).settle(
      night.id,
      now: night.plan.wakeTime,
      catalog: testCatalog.guests,
      activeEventIds: const {},
    );
  }
}
