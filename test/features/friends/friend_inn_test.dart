import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/friends/friends_server.dart';

import '../../data/remote/support.dart';

void main() {
  test('reads what the app of a friend has sent', () {
    final visit = FriendInn.parse('mina', savedGame().toInn());
    expect(visit.inn.name, 'Bat Towers');
    expect(
      visit.inn.areas[AreaId.lobby],
      Area(AreaId.lobby, level: 3, damage: 20),
    );
    expect(visit.inn.areas, hasLength(3));
    expect(visit.decorations.single.decorationId, 'lamp');
    expect(visit.guestIds, ['bat', 'sleepy_ghost']);
    expect(visit, FriendInn.parse('mina', savedGame().toInn()));
  });

  test('leaves out what only a newer version knows', () {
    final visit = FriendInn.parse('mina', {
      'name': 'New',
      'areas': [
        {'id': 'lobby', 'level': 1, 'damage': 0},
        {'id': 'attic', 'level': 1, 'damage': 0},
        {'id': 'tower', 'level': 9, 'damage': 0},
      ],
      'decorations': [
        {'decoration_id': 'lamp', 'area': 'attic', 'x': 1, 'y': 1},
        'lamp',
      ],
      'guests': <Object?>[],
    });
    expect(visit.inn.areas.keys, [AreaId.lobby]);
    expect(visit.decorations, isEmpty);
  });

  test('refuses an inn without a lobby, and what is no inn', () {
    for (final row in <Map<String, Object?>>[
      {},
      {
        'name': 'Empty',
        'areas': <Object?>[],
        'decorations': <Object?>[],
        'guests': <Object?>[],
      },
    ]) {
      expect(() => FriendInn.parse('mina', row), throwsFormatException);
    }
  });

  test('hides the basement from those who have not found theirs', () {
    final visit = FriendInn.parse('mina', {
      'name': 'Deep',
      'areas': [
        for (final id in ['lobby', 'basement'])
          {'id': id, 'level': 1, 'damage': 50},
      ],
      'decorations': [
        for (final area in ['lobby', 'basement'])
          {'decoration_id': 'lamp', 'area': area, 'x': 1, 'y': 1},
      ],
      'guests': <Object?>[],
    });
    final seen = visit.seenBy({AreaId.lobby});
    expect(seen.inn.areas.keys, [AreaId.lobby]);
    expect(seen.decorations, hasLength(1));
    expect(visit.seenBy({AreaId.lobby, AreaId.basement}), visit);
  });
}
