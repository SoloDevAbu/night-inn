import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/game/inn/inn_crowd.dart';
import 'package:night_inn/game/inn/inn_layout.dart';

import 'support.dart';

InnCrowd crowdIn(Inn inn, {int guests = 6, bool isNight = false}) =>
    InnCrowd(seed: inn.seed)..update(sceneOf(inn, guests), isNight: isNight);

void run(InnCrowd crowd, int steps, [void Function()? check]) {
  for (var i = 0; i < steps; i++) {
    crowd.step();
    check?.call();
  }
}

List<Object> snapshot(InnCrowd crowd) => [
  for (final walker in crowd.walkers)
    (walker.id, walker.x, walker.y, walker.pose, walker.isVisible),
];

void main() {
  test('the innkeeper is there from the first day', () {
    final crowd = crowdIn(innWith({}), guests: 0);
    expect(crowd.walkers.single.id, InnCrowd.innkeeperId);
    run(crowd, 5000, () {
      expect(crowd.walkers.single.area, AreaId.lobby);
    });
  });

  test('the same seed gives the same strolls', () {
    final a = crowdIn(fullInn);
    final b = crowdIn(fullInn);
    run(a, 3000);
    run(b, 3000);
    expect(snapshot(a), snapshot(b));

    final other = crowdIn(innWith({}, seed: 8));
    run(other, 3000);
    expect(snapshot(other), isNot(snapshot(a)));
  });

  test('guests visit every room, one pixel at a time and on its floor', () {
    final crowd = crowdIn(fullInn);
    final seen = <AreaId>{};
    var before = [for (final w in crowd.walkers) (w.x, w.y)];
    run(crowd, 30000, () {
      for (final (index, walker) in crowd.walkers.indexed) {
        final (x, y) = before[index];
        expect((walker.x - x).abs(), lessThanOrEqualTo(1));
        if (walker.y != y) expect(walker.x, InnLayout.stairsX);
        expect((walker.y - InnLayout.floorY) % InnLayout.roomHeight, 0);
        if (walker.pose == WalkerPose.idle) seen.add(walker.area);
      }
      before = [for (final w in crowd.walkers) (w.x, w.y)];
    });
    expect(seen, AreaId.values.toSet());
  });

  test('guests leave the desk to the innkeeper', () {
    final crowd = crowdIn(innWith({}));
    run(crowd, 20000, () {
      for (final walker in crowd.walkers.skip(1)) {
        if (walker.pose == WalkerPose.idle && walker.area == AreaId.lobby) {
          expect(
            (walker.x - InnLayout.deskX).abs(),
            greaterThanOrEqualTo(InnLayout.deskRoom),
          );
        }
      }
    });
  });

  test('guests stay out of locked areas', () {
    final crowd = crowdIn(innWith({}));
    run(crowd, 20000, () {
      for (final walker in crowd.walkers) {
        expect(walker.area, isIn([AreaId.lobby, AreaId.bedrooms]));
      }
    });
  });

  test('guests leave a room when it gets wrecked, and nobody is lost', () {
    final crowd = crowdIn(fullInn, guests: 10);
    run(crowd, 1000);
    final wrecked = innWith({
      for (final area in AreaId.values) area: area == AreaId.kitchen ? 80 : 0,
    });
    crowd.update(sceneOf(wrecked, 10), isNight: false);
    run(crowd, 1500);
    run(crowd, 10000, () {
      expect(crowd.walkers, hasLength(11));
      for (final walker in crowd.walkers) {
        // They still pass through on the way to the garden.
        if (walker.pose == WalkerPose.idle) {
          expect(walker.area, isNot(AreaId.kitchen));
        }
      }
    });
  });

  group('at night', () {
    test('the first three guests are asleep in their own beds', () {
      final crowd = crowdIn(fullInn, isNight: true);
      final sleepers = crowd.walkers.where(
        (walker) => walker.pose == WalkerPose.sleep,
      );
      expect(sleepers.map((walker) => walker.id), [
        'guest0',
        'guest1',
        'guest2',
      ]);
      expect(sleepers.map((walker) => walker.x), InnLayout.bedXs);
      expect(sleepers.map((walker) => walker.area).toSet(), {AreaId.bedrooms});
      final before = snapshot(crowd).sublist(1, 4);
      run(crowd, 5000);
      expect(snapshot(crowd).sublist(1, 4), before);
    });

    test('guests walk to bed, and get up in the morning', () {
      final crowd = crowdIn(fullInn);
      run(crowd, 500);
      crowd.update(sceneOf(fullInn, 6), isNight: true);
      run(crowd, 1000);
      expect(
        crowd.walkers.where((walker) => walker.pose == WalkerPose.sleep),
        hasLength(3),
      );

      crowd.update(sceneOf(fullInn, 6), isNight: false);
      expect(
        crowd.walkers.where((walker) => walker.pose == WalkerPose.sleep),
        isEmpty,
      );
    });

    test('nobody sleeps in wrecked bedrooms', () {
      final crowd = crowdIn(innWith({AreaId.bedrooms: 80}), isNight: true);
      run(crowd, 2000, () {
        for (final walker in crowd.walkers) {
          expect(walker.area, AreaId.lobby);
          expect(walker.pose, isNot(WalkerPose.sleep));
        }
      });
    });
  });

  test('a new guest comes in through the front door', () {
    final crowd = crowdIn(innWith({}), guests: 2);
    run(crowd, 700);
    final before = snapshot(crowd);
    crowd.update(sceneOf(innWith({}), 3), isNight: false);

    expect(snapshot(crowd).take(3), before);
    expect(crowd.walkers.last.id, 'guest2');
    expect(crowd.walkers.last.area, AreaId.lobby);
    expect(crowd.walkers.last.x, InnLayout.wallGap);
  });

  test('guests who arrive together come in one after the other', () {
    final crowd = crowdIn(innWith({}), guests: 0)
      ..update(sceneOf(innWith({}), 4), isNight: false);
    final arrivals = crowd.walkers.skip(1).toList();
    expect(arrivals.where((walker) => walker.isVisible), hasLength(1));
    run(crowd, 600, () {
      final spots = [
        for (final walker in arrivals)
          if (walker.isVisible && walker.pose == WalkerPose.idle)
            (walker.x, walker.y),
      ];
      expect(spots.toSet(), hasLength(spots.length));
    });
    expect(arrivals.every((walker) => walker.isVisible), isTrue);
  });

  group('without motion', () {
    InnCrowd change(Inn inn, {int guests = 6, bool isNight = false}) =>
        crowdIn(fullInn, guests: 2)
          ..update(sceneOf(inn, guests), isNight: isNight)
          ..settle();

    void expectSettled(InnCrowd crowd) {
      expect(crowd.walkers.every((walker) => walker.isVisible), isTrue);
      expect(
        crowd.walkers.map((walker) => walker.pose),
        isNot(contains(WalkerPose.walk)),
      );
      expect({
        for (final walker in crowd.walkers) (walker.x, walker.y),
      }, hasLength(crowd.walkers.length));
    }

    test('arrivals stand in free spots at once', () {
      expectSettled(change(fullInn, guests: 8));
    });

    test('guests are in bed at night and up in the morning', () {
      final crowd = change(fullInn, isNight: true);
      expectSettled(crowd);
      Iterable<InnWalker> asleep() =>
          crowd.walkers.where((walker) => walker.pose == WalkerPose.sleep);
      expect(asleep().map((walker) => walker.x), InnLayout.bedXs);

      crowd
        ..update(sceneOf(fullInn, 6), isNight: false)
        ..settle();
      expect(asleep(), isEmpty);
      expectSettled(crowd);
    });

    test('guests are out of rooms that get wrecked', () {
      final crowd = change(
        innWith({
          for (final area in AreaId.values) area: area == AreaId.lobby ? 0 : 80,
        }),
        guests: 2,
      );
      expectSettled(crowd);
      for (final walker in crowd.walkers) {
        expect(walker.area, AreaId.lobby);
      }
    });

    test('guests who are settled stay where they are', () {
      final crowd = change(fullInn);
      final before = snapshot(crowd);
      crowd
        ..update(sceneOf(fullInn, 6), isNight: false)
        ..settle();
      expect(snapshot(crowd), before);
    });
  });

  test('changes at any moment never leave anyone stuck or out of place', () {
    final states = [
      fullInn,
      innWith({for (final area in AreaId.values) area: 80}),
      innWith({for (final area in AreaId.values) area: area.index * 15}),
    ];
    final crowd = crowdIn(fullInn);
    for (var round = 0; round < 400; round++) {
      crowd.update(
        sceneOf(states[round % states.length], 6),
        isNight: round % 5 < 2,
      );
      run(crowd, round * 7 % 90, () {
        for (final walker in crowd.walkers) {
          expect((walker.y - InnLayout.floorY) % InnLayout.roomHeight, 0);
          if (walker.pose == WalkerPose.sleep) {
            expect(walker.x, isIn(InnLayout.bedXs));
            expect(walker.area, AreaId.bedrooms);
          }
        }
      });
    }
    crowd.update(sceneOf(fullInn, 6), isNight: false);
    final still = {for (final walker in crowd.walkers) walker.id: walker.x};
    final moved = <String>{};
    run(crowd, 1000, () {
      for (final walker in crowd.walkers) {
        if (walker.x != still[walker.id]) moved.add(walker.id);
      }
    });
    expect(moved, hasLength(7));
  });
}
