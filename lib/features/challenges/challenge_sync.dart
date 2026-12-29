import 'package:night_inn/data/economy/wallet_repository.dart';
import 'package:night_inn/data/night/night_repository.dart';
import 'package:night_inn/data/night/night_result.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/domain/balance/challenge_balance.dart';
import 'package:night_inn/domain/challenge/challenge.dart';
import 'package:night_inn/domain/core/utc.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/local_time_zone.dart';
import 'package:night_inn/features/challenges/challenges_server.dart';

/// Brings the user's nights into the challenges of their groups, and pays the
/// reward.
final class ChallengeSync {
  const new({
    required this._server,
    required this._nights,
    required this._wallet,
    required this._clock,
    required this._zone,
  });

  final ChallengesServer _server;
  final NightRepository _nights;
  final WalletRepository _wallet;
  final UtcClock _clock;
  final LocalTimeZone _zone;

  /// The Monday of this week.
  LocalDate get week => Challenge.weekOf(_zone.dateAt(_clock()));

  /// Loads the groups with the challenges of this week and the last one, and
  /// tells the server first what the nights of [me] add to them.
  Future<Reply<List<ChallengeGroup>>> load(String me) async {
    final thisWeek = week;
    final lastWeek = thisWeek.addDays(-7);
    var reply = await _server.loadGroups(lastWeek);
    if (reply case Done(:final value)
        when value.any(
          (group) => group.hasCompany && group.challengeOf(thisWeek) == null,
        )) {
      final started = await _server.startChallenges(thisWeek);
      // Without a new challenge there is still the rest to see.
      if (started is Done) reply = await _server.loadGroups(lastWeek);
    }
    if (reply is! Done<List<ChallengeGroup>>) return reply;
    if (reply.value.isEmpty) return reply;

    final records = await _nights.loadHistory(lastWeek, thisWeek.addDays(6));
    return Done([
      for (final group in reply.value)
        group.withChallenges([
          for (final challenge in group.challenges)
            await _tell(group, challenge, me, records),
        ]),
    ]);
  }

  Future<Challenge> _tell(
    ChallengeGroup group,
    Challenge challenge,
    String me,
    List<NightRecord> records,
  ) async {
    final count = _count(challenge, records);
    // Never less than the server knows: after moving to a new phone, the old
    // nights are not in the history.
    if (count <= (challenge.nights[me] ?? 0)) return challenge;
    final reply = await _server.sendNights(group.id, challenge.week, count);
    // The server refuses a week that was over before the user joined.
    return reply is Done ? challenge.withNights(me, count) : challenge;
  }

  static int _count(Challenge challenge, List<NightRecord> records) => {
    for (final NightRecord(:night, :result) in records)
      if (result != null &&
          Challenge.weekOf(night.plan.date) == challenge.week &&
          challenge.kind.counts(result.score, result.grade))
        // A date can come twice after a flight west.
        night.plan.date,
  }.length;

  static String rewardId(ChallengeGroup group, Challenge challenge) =>
      'challenge-${group.id}-${challenge.week}';

  /// Pays the reward to [me], however often it is called. Returns whether it
  /// was paid just now.
  Future<bool> collect(
    ChallengeGroup group,
    Challenge challenge,
    String me,
  ) async {
    if (!challenge.rewards(me)) return false;
    final result = await _wallet.pay(
      CoinEntry(
        id: rewardId(group, challenge),
        amount: ChallengeBalance.reward,
        reason: CoinReason.quest,
        at: _clock(),
      ),
    );
    return result == PaymentResult.saved;
  }

  /// Which of these rewards [collect] has paid.
  Future<Set<String>> loadCollected(Iterable<String> rewardIds) =>
      _wallet.loadKnown(rewardIds);
}
