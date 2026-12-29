import 'package:night_inn/data/night/night_result.dart';
import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/night/night_score.dart';

/// All that a morning story may know about a night. The server refuses
/// anything else, and numbers that are out of range.
///
/// Sounds are left out on purpose. A story is kept, and someone who deletes
/// their recordings also deletes when they snored or talked.
final class SleepStats extends Value {
  const new({
    required this.grade,
    required this.minutesAsleep,
    required this.minutesPlanned,
    required this.minutesLate,
    required this.slips,
    required this.streak,
  });

  /// The stats of a settled night. [streak] is the one that it led to, or 0 if
  /// that is not known any more.
  factory of(NightRecord record, {required int streak}) {
    final NightRecord(:night, :result) = record;
    if (result == null) throw StateError('The night is not settled');
    return SleepStats(
      grade: result.grade,
      minutesAsleep: night.timeAsleep.inMinutes.clamp(0, _day),
      minutesPlanned: night.plan.length.inMinutes.clamp(1, _day),
      minutesLate: night.lateness.inMinutes.clamp(0, _day),
      slips: result.score.slips.clamp(0, 1000),
      streak: streak.clamp(0, 100000),
    );
  }

  static const int _day = 24 * 60;

  final NightGrade grade;
  final int minutesAsleep;
  final int minutesPlanned;
  final int minutesLate;
  final int slips;
  final int streak;

  Map<String, Object> toJson() => {
    'grade': grade.name,
    'minutesAsleep': minutesAsleep,
    'minutesPlanned': minutesPlanned,
    'minutesLate': minutesLate,
    'slips': slips,
    'streak': streak,
  };

  @override
  List<Object?> get props => [
    grade,
    minutesAsleep,
    minutesPlanned,
    minutesLate,
    slips,
    streak,
  ];
}
