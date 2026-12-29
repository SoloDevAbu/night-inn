import 'package:night_inn/domain/balance/balance.dart';
import 'package:night_inn/domain/balance/challenge_balance.dart';
import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/time/local_date.dart';

/// Which nights a challenge counts. None of them says when somebody slept.
enum ChallengeKind {
  goodNights('good_nights'),
  onTimeNights('on_time_nights'),

  /// Without a slip, and without much time in the chosen apps after an
  /// emergency unlock. The unlock itself never costs a night.
  calmNights('calm_nights');

  new(this.id);

  /// What the server calls it, so do not change it.
  final String id;

  /// Null for one from a newer version of the app.
  static ChallengeKind? of(String id) =>
      values.where((kind) => kind.id == id).firstOrNull;

  /// [inApps] is [Night.timeInApps]. The phone decides this alone, so a group
  /// never learns why a night did not count.
  bool counts(NightScore score, NightGrade grade, {required Duration inApps}) =>
      switch (this) {
        goodNights => grade.isGood,
        onTimeNights => score.punctuality >= Balance.punctualityPoints,
        calmNights =>
          score.slips == 0 && inApps < ChallengeBalance.restlessTime,
      };
}

/// What a group does together in one week.
final class Challenge extends Value {
  new({
    required this.week,
    required this.kind,
    required this.target,
    required Map<String, int> nights,
    this.stayedWon = false,
  }) : nights = Map.unmodifiable(nights);

  /// The Monday on which it begins.
  final LocalDate week;
  final ChallengeKind kind;

  /// In nights, for all members together.
  final int target;

  /// What each member has done so far, by their id.
  final Map<String, int> nights;

  /// Whether the server has seen the group reach the target. That stays, even
  /// if somebody leaves and takes their nights along.
  final bool stayedWon;

  int get total => nights.values.fold(0, (sum, nights) => sum + nights);
  bool get isWon => stayedWon || total >= target;

  /// Whether the server still takes nights for this week, as in
  /// `private.is_challenge_open()`. It leaves two days for the last night, and
  /// for phones that were offline.
  bool isOpenAt(DateTime now) {
    final utc = now.toUtc();
    final today = LocalDate(utc.year, utc.month, utc.day);
    return today >= week.addDays(-1) && today <= week.addDays(8);
  }

  /// Whether [member] gets the reward. Someone who has not managed a single
  /// night does not, so it is worth joining in.
  bool rewards(String member) => isWon && (nights[member] ?? 0) > 0;

  Challenge withNights(String member, int count) => Challenge(
    week: week,
    kind: kind,
    target: target,
    nights: {...nights, member: count},
    stayedWon: stayedWon,
  );

  /// How the ids of all rewards begin in the coin history.
  static const rewardIds = 'challenge-';

  /// The Monday of the week that [date] is in.
  static LocalDate weekOf(LocalDate date) =>
      date.addDays(DateTime.monday - date.weekday);

  @override
  List<Object?> get props => [week, kind, target, nights, stayedWon];
}
