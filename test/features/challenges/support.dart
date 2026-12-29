import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:night_inn/domain/challenge/challenge.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/features/challenges/challenges_providers.dart';
import 'package:night_inn/features/challenges/challenges_server.dart';
import 'package:night_inn/features/challenges/fake_challenges_server.dart';

import '../../domain/support.dart';
import '../progress/support.dart';

/// A Friday.
final friday = DateTime.utc(2027, 1, 1, 12);
final thisWeek = LocalDate(2026, 12, 28);
final lastWeek = LocalDate(2026, 12, 21);

Challenge challenge({
  LocalDate? week,
  ChallengeKind kind = ChallengeKind.goodNights,
  int target = 8,
  Map<String, int> nights = const {},
  bool stayedWon = false,
}) => Challenge(
  week: week ?? thisWeek,
  kind: kind,
  target: target,
  nights: nights,
  stayedWon: stayedWon,
);

ChallengeGroup owls([List<Challenge> challenges = const []]) => ChallengeGroup(
  id: 'owls',
  name: 'Sleepy Owls',
  members: [
    GroupMember(id: 'mina', name: 'Mina'),
    GroupMember(id: 'me', name: 'Ann'),
  ],
  challenges: challenges,
);

extension ChallengesContainer on ProviderContainer {
  /// Settles a night for each of these dates in December 2026, in order. With
  /// [inApps], the user unlocked the apps and used them for that long.
  Future<void> sleep(
    Iterable<int> days, {
    int slips = 0,
    Duration? inApps,
  }) async {
    for (final day in days) {
      final date = LocalDate(2026, 12, day);
      final plan = plannedNight(date.daysSince(LocalDate(2026, 6, 1)));
      final from = plan.bedtime.add(const Duration(hours: 1));
      await settle(
        inApps == null
            ? finishedNight(plan: plan, slips: slips)
            : Night.open(id: 'night-$date', plan: plan, at: plan.bedtime)
                  .withEvent(EmergencyUnlocked(from))
                  .close(plan.wakeTime)
                  .withAppUse([(from: from, to: from.add(inApps))]),
      );
    }
  }
}

Override challengesWith(FakeChallengesServer server) =>
    challengesServerProvider.overrideWithValue(server);
