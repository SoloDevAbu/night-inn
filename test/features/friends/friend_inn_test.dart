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

  test('shows each guest once, and no more than an inn sends', () {
    final visit = FriendInn.parse('mina', {
      'name': 'Full',
      'areas': [
        {'id': 'lobby', 'level': 1, 'damage': 0},
      ],
      'decorations': <Object?>[],
      'guests': ['bat', 'bat', for (var i = 0; i < 20; i++) 'guest$i'],
    });
    expect(visit.guestIds, hasLength(12));
    expect(visit.guestIds.toSet(), hasLength(12));
  });

  test('shortens the names that others chose', () {
    final long = '👻' * 200;
    final short = '${'👻' * 24}…';
    final friend = Friend(id: 'mina', name: long, innName: long);
    expect(friend.name, short);
    expect(friend.innName, short);
    expect(BlockedPerson(id: 'mina', name: long).name, short);
    for (final fine in ['👻' * 24, 'e\u0301' * 24]) {
      expect(Friend(id: 'mina', name: fine).name, fine);
    }
    // These count as a single character.
    for (final trick in ['\u1100' * 200, '👻\u200d' * 100]) {
      final name = Friend(id: 'mina', name: trick).name;
      expect(name.runes, hasLength(25));
      expect(trick, startsWith(name.substring(0, name.length - 1)));
    }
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
