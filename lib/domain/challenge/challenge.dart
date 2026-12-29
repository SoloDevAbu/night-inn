import 'package:night_inn/domain/balance/balance.dart';
import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/time/local_date.dart';

/// Which nights a challenge counts. None of them says when somebody slept.
enum ChallengeKind {
  goodNights('good_nights'),
  onTimeNights('on_time_nights'),

  /// Without a slip. An emergency unlock is none, as everywhere in the game.
  calmNights('calm_nights');

  new(this.id);

  /// What the server calls it, so do not change it.
  final String id;

  /// Null for one from a newer version of the app.
  static ChallengeKind? of(String id) =>
      values.where((kind) => kind.id == id).firstOrNull;

  bool counts(NightScore score, NightGrade grade) => switch (this) {
    goodNights => grade.isGood,
    onTimeNights => score.punctuality >= Balance.punctualityPoints,
    calmNights => score.slips == 0,
  };
}

/// What a group does together in one week.
final class Challenge extends Value {
  new({
    required this.week,
    required this.kind,
    required this.target,
    required Map<String, int> nights,
  }) : nights = Map.unmodifiable(nights);

  /// The Monday on which it begins.
  final LocalDate week;
  final ChallengeKind kind;

  /// In nights, for all members together.
  final int target;

  /// What each member has done so far, by their id.
  final Map<String, int> nights;

  int get total => nights.values.fold(0, (sum, nights) => sum + nights);
  bool get isWon => total >= target;

  /// Whether [member] gets the reward. Someone who has not managed a single
  /// night does not, so it is worth joining in.
  bool rewards(String member) => isWon && (nights[member] ?? 0) > 0;

  Challenge withNights(String member, int count) => Challenge(
    week: week,
    kind: kind,
    target: target,
    nights: {...nights, member: count},
  );

  /// The Monday of the week that [date] is in.
  static LocalDate weekOf(LocalDate date) =>
      date.addDays(DateTime.monday - date.weekday);

  @override
  List<Object?> get props => [week, kind, target, nights];
}
