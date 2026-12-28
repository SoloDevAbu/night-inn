import 'package:night_inn/domain/core/utc.dart';
import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/night/night_score.dart';

/// What a settled night brought, as it was saved.
final class NightResult extends Value {
  new({
    required this.score,
    required this.total,
    required this.grade,
    required List<String> guestIds,
    required this.coins,
    required DateTime settledAt,
  }) : guestIds = List.unmodifiable(guestIds),
       settledAt = requireUtc(settledAt, 'settledAt');

  /// The parts of the score. Show [total] and [grade] instead of working them
  /// out from this, or old nights change when the game is balanced.
  final NightScore score;
  final int total;
  final NightGrade grade;

  /// Who arrived, in order.
  final List<String> guestIds;
  final int coins;
  final DateTime settledAt;

  @override
  List<Object?> get props => [score, total, grade, guestIds, coins, settledAt];
}

/// A night and, once it is settled, its result.
final class NightRecord extends Value {
  const new(this.night, this.result);

  final Night night;
  final NightResult? result;

  @override
  List<Object?> get props => [night, result];
}
