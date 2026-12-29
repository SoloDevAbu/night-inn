import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/challenge/challenge.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/time/local_date.dart';

void main() {
  test('each kind counts its own nights', () {
    Set<ChallengeKind> counted({
      int punctuality = 0,
      int slips = 5,
      NightGrade grade = NightGrade.rough,
    }) => {
      for (final kind in ChallengeKind.values)
        if (kind.counts(
          NightScore(punctuality: punctuality, sleep: 0, calm: 0, slips: slips),
          grade,
        ))
          kind,
    };
    expect(counted(), isEmpty);
    expect(counted(grade: NightGrade.good), {ChallengeKind.goodNights});
    expect(counted(grade: NightGrade.wonderful), {ChallengeKind.goodNights});
    expect(counted(punctuality: 34), isEmpty);
    expect(counted(punctuality: 35), {ChallengeKind.onTimeNights});
    expect(counted(slips: 0), {ChallengeKind.calmNights});
    expect(counted(slips: 1), isEmpty);
  });

  test('knows the names of the server', () {
    expect(ChallengeKind.of('calm_nights'), ChallengeKind.calmNights);
    expect(ChallengeKind.of('loud_nights'), isNull);
  });

  test('a week starts on Monday, also across years', () {
    expect(Challenge.weekOf(LocalDate(2026, 12, 28)), LocalDate(2026, 12, 28));
    expect(Challenge.weekOf(LocalDate(2027, 1, 3)), LocalDate(2026, 12, 28));
    expect(Challenge.weekOf(LocalDate(2027, 1, 4)), LocalDate(2027, 1, 4));
  });

  test('rewards those who took part, once the group has won', () {
    Challenge challenge(int mina) => Challenge(
      week: LocalDate(2026, 12, 28),
      kind: ChallengeKind.goodNights,
      target: 8,
      nights: {'mina': mina, 'me': 3, 'omar': 0},
    );
    expect(challenge(4).isWon, isFalse);
    expect(challenge(4).rewards('me'), isFalse);
    expect(challenge(5).isWon, isTrue);
    expect(challenge(5).rewards('me'), isTrue);
    expect(challenge(5).rewards('omar'), isFalse);
    expect(challenge(5).rewards('stranger'), isFalse);
    expect(challenge(4).withNights('me', 4).total, 8);
  });
}
