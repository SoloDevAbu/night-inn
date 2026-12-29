import 'dart:math';

import 'package:night_inn/data/economy/wallet_repository.dart';
import 'package:night_inn/data/night/night_repository.dart';
import 'package:night_inn/data/night/night_result.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/settings/settings_store.dart';
import 'package:night_inn/domain/balance/challenge_balance.dart';
import 'package:night_inn/domain/challenge/challenge.dart';
import 'package:night_inn/domain/core/utc.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/local_time_zone.dart';
import 'package:night_inn/features/challenges/challenges_server.dart';

enum RewardState {
  waiting,
  collected,

  /// The user has had as many for this week as there can be.
  tooMany,
}

/// Brings the user's nights into the challenges of their groups, and pays the
/// reward.
final class ChallengeSync {
  new({
    required this._server,
    required this._nights,
    required this._wallet,
    required this._settings,
    required this._clock,
    required this._zone,
  });

  final ChallengesServer _server;
  final NightRepository _nights;
  final WalletRepository _wallet;
  final SettingsStore _settings;
  final UtcClock _clock;
  final LocalTimeZone _zone;

  /// The Monday of this week.
  LocalDate get week => Challenge.weekOf(_zone.dateAt(_clock()));

  /// One at a time, because each reads and changes the notes.
  Future<void> _lastLoad = Future.value();

  /// Loads the groups with the challenges of this week and the last one, and
  /// tells the server first what the nights of [me] add to them.
  Future<Reply<List<ChallengeGroup>>> load(String me) {
    final load = _lastLoad.then((_) => _load(me));
    _lastLoad = load.then((_) {}, onError: (_) {});
    return load;
  }

  Future<Reply<List<ChallengeGroup>>> _load(String me) async {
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
    if (!challenge.isOpenAt(_clock())) return challenge;
    final key = '$me ${group.id} ${challenge.week}';
    final known = challenge.nights[me] ?? 0;
    var note = _readNote(key);
    if (note == null) {
      // Saved before this phone sends anything, so the nights that the server
      // knows by now are from an old phone. They are not in the history here.
      note = '$known';
      await _writeNote(key, note);
    }
    if (note == _refused) return challenge;
    final count = min(7, int.parse(note) + _count(challenge, records));
    if (count <= known) return challenge;
    final reply = await _server.sendNights(group.id, challenge.week, count);
    if (reply case Failed(problem: BackendProblem.refused, code: '42501')
        when challenge.week < week) {
      // It was over before the user joined, and that will not change.
      await _writeNote(key, _refused);
    }
    return reply is Done ? challenge.withNights(me, count) : challenge;
  }

  /// What this phone knows about the weeks that it has seen: how many nights of
  /// the user were from an old phone, or [_refused]. Each line begins with the
  /// ids of the user and the group, and the week.
  static const _notes = 'challenges.weeks';
  static const _refused = 'refused';

  List<String> _readNotes() => switch (_settings.read(_notes)) {
    final List<Object?> notes => notes.cast(),
    _ => const [],
  };

  String? _readNote(String key) => _readNotes()
      .where((note) => note.startsWith('$key '))
      .firstOrNull
      ?.substring(key.length + 1);

  Future<void> _writeNote(String key, String value) {
    final lastWeek = week.addDays(-7);
    return _settings.write(_notes, [
      for (final note in _readNotes())
        if (!note.startsWith('$key ') &&
            LocalDate.parse(note.split(' ')[2]) >= lastWeek)
          note,
      '$key $value',
    ]);
  }

  static int _count(Challenge challenge, List<NightRecord> records) => {
    for (final NightRecord(:night, :result) in records)
      if (result != null &&
          Challenge.weekOf(night.plan.date) == challenge.week &&
          challenge.kind.counts(
            result.score,
            result.grade,
            inApps: night.timeInApps,
          ))
        // A date can come twice after a flight west.
        night.plan.date,
  }.length;

  static String _rewardsOf(LocalDate week) => '${Challenge.rewardIds}$week-';

  static String _rewardId(String groupId, LocalDate week) =>
      '${_rewardsOf(week)}$groupId';

  /// Pays the reward to [me], however often it is called. Returns whether it
  /// was paid just now.
  Future<bool> collect(
    ChallengeGroup group,
    Challenge challenge,
    String me,
  ) async {
    if (!challenge.rewards(me)) return false;
    return await _wallet.payUpTo(
      ChallengeBalance.rewardsPerWeek,
      CoinEntry(
        id: _rewardId(group.id, challenge.week),
        amount: ChallengeBalance.reward,
        reason: CoinReason.quest,
        at: _clock(),
      ),
      prefix: _rewardsOf(challenge.week),
    );
  }

  /// What has become of the reward for a week that this group has won.
  Future<RewardState> loadReward(String groupId, LocalDate week) async {
    final paid = await _wallet.loadKnownWith(_rewardsOf(week));
    return switch (paid) {
      _ when paid.contains(_rewardId(groupId, week)) => RewardState.collected,
      _ when paid.length >= ChallengeBalance.rewardsPerWeek =>
        RewardState.tooMany,
      _ => RewardState.waiting,
    };
  }
}
