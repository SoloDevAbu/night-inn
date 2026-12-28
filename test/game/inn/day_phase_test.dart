import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/time/wall_time.dart';
import 'package:night_inn/game/inn/day_phase.dart';

void main() {
  test('every hour has the phase that started last', () {
    expect(
      [
        for (final hour in [0, 4, 5, 7, 8, 17, 18, 20, 21, 23])
          DayPhase.at(WallTime(hour, 59)).name,
      ],
      [
        ...['night', 'night', 'dawn', 'dawn', 'day', 'day', 'dusk', 'dusk'],
        ...['night', 'night'],
      ],
    );
  });

  test('the next phase starts when the time that remains is over', () {
    for (var minutes = 0; minutes < 24 * 60; minutes++) {
      final time = WallTime.fromMinutes(minutes);
      final phase = DayPhase.at(time);
      final remaining = phase.remainingAt(time).inMinutes;
      expect(remaining, greaterThan(0));
      WallTime after(int more) =>
          WallTime.fromMinutes((minutes + more) % (24 * 60));
      expect(DayPhase.at(after(remaining - 1)), phase);
      expect(DayPhase.at(after(remaining)), isNot(phase));
    }
  });
}
