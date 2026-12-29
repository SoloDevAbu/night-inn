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
      Duration inApps = Duration.zero,
    }) => {
      for (final kind in ChallengeKind.values)
        if (kind.counts(
          NightScore(punctuality: punctuality, sleep: 0, calm: 0, slips: slips),
          grade,
          inApps: inApps,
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
    // Something urgent after an emergency unlock is fine, scrolling is not.
    expect(counted(slips: 0, inApps: const Duration(minutes: 29)), {
      ChallengeKind.calmNights,
    });
    expect(counted(slips: 0, inApps: const Duration(minutes: 30)), isEmpty);
    // The others look at the score, which has less sleep in it already.
    expect(
      counted(
        punctuality: 35,
        grade: NightGrade.good,
        inApps: const Duration(hours: 1),
      ),
      {ChallengeKind.goodNights, ChallengeKind.onTimeNights},
    );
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
