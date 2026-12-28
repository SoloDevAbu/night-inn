import 'package:night_inn/domain/core/seeded_random.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/game/inn/inn_layout.dart';
import 'package:night_inn/game/inn/inn_scene_state.dart';

enum WalkerPose { idle, walk, sleep }

/// Someone who strolls around the inn, one art pixel per step.
class InnWalker {
  new _(this.id, int seed)
    : _random = SeededRandom.from([seed, ...id.codeUnits]);

  /// The guest's id, or [InnCrowd.innkeeperId].
  final String id;
  final SeededRandom _random;

  int _floor = 0;
  int _x = 0;
  WalkerPose _pose = WalkerPose.idle;
  bool _facesLeft = false;
  int _poseSteps = 0;

  Set<AreaId> _areas = const {};
  int? _bedX;

  /// Where they are going. Null while they rest.
  (int, int)? _target;
  int _restSteps = 0;
  int _stairSteps = 0;

  /// How long they still wait outside for those who arrived before them.
  int _doorSteps = 0;

  /// The middle of their feet, as a world position.
  int get x => _x;
  int get y => _floor * InnLayout.roomHeight + InnLayout.floorY;
  AreaId get area => InnLayout.areaOn(_floor, _x);

  WalkerPose get pose => _pose;
  bool get facesLeft => _facesLeft;

  /// How many steps the pose has lasted, for its animation.
  int get poseSteps => _poseSteps;

  /// False while they are on the stairs between two floors, or still outside.
  bool get isVisible => _stairSteps == 0 && _doorSteps == 0;

  static const _stepsPerFloor = 14;
  static const _stepsPerArrival = 30;

  void _place(InnCrowd crowd) {
    final bedX = _bedX;
    if (bedX != null) {
      _floor = InnLayout.floorOf(AreaId.bedrooms);
      _x = bedX;
      _setPose(WalkerPose.sleep);
    } else {
      final (floor, x) = _pickSpot(crowd);
      _floor = floor;
      _x = x;
      _facesLeft = _random.chance(50);
      _rest();
    }
    // Otherwise everyone would breathe in step.
    _poseSteps = _random.nextInt(60);
  }

  /// Comes in through the front door after [before] others.
  void _enter(InnCrowd crowd, int before) {
    _floor = 0;
    _x = InnLayout.wallGap;
    _doorSteps = before * _stepsPerArrival;
    final bedX = _bedX;
    _goTo(
      bedX == null
          ? _pickSpot(crowd)
          : (InnLayout.floorOf(AreaId.bedrooms), bedX),
    );
  }

  /// Puts them where they are going right away.
  void _settle(InnCrowd crowd) {
    final bedX = _bedX;
    if (bedX == null && _target == null && _restSteps > 1) return;
    final (floor, x) = bedX == null
        ? _target ?? _pickSpot(crowd)
        : (InnLayout.floorOf(AreaId.bedrooms), bedX);
    _floor = floor;
    _x = x;
    _target = null;
    _stairSteps = 0;
    _doorSteps = 0;
    if (bedX == null) {
      _rest();
    } else {
      _facesLeft = false;
      _setPose(WalkerPose.sleep);
    }
  }

  void _plan(Set<AreaId> areas, int? bedX) {
    final hadBed = _bedX != null;
    _areas = areas;
    _bedX = bedX;
    if (bedX != null) {
      if (_pose != WalkerPose.sleep || _x != bedX) {
        _goTo((InnLayout.floorOf(AreaId.bedrooms), bedX));
      }
      return;
    }
    final target = _target;
    final goal = target == null ? area : InnLayout.areaOn(target.$1, target.$2);
    // Gets up, or leaves a place where nobody can stay. The next step picks
    // somewhere else.
    if (hadBed || !areas.contains(goal)) {
      _target = null;
      _restSteps = 1;
      if (_stairSteps == 0) _setPose(WalkerPose.idle);
    }
  }

  void _step(InnCrowd crowd) {
    if (_doorSteps > 0) {
      _doorSteps--;
      return;
    }
    _poseSteps++;
    final target = _target;
    if (target == null) {
      if (_stairSteps > 0) _stairSteps--;
      if (_pose != WalkerPose.sleep && --_restSteps <= 0) {
        _goTo(_pickSpot(crowd));
      }
      return;
    }

    final (floor, targetX) = target;
    if (_stairSteps > 0) {
      if (--_stairSteps == 0) _floor = floor;
      return;
    }
    final nextX = floor == _floor ? targetX : InnLayout.stairsX;
    if (_x != nextX) {
      _facesLeft = nextX < _x;
      _x += _facesLeft ? -1 : 1;
      return;
    }
    if (floor != _floor) {
      _stairSteps = (floor - _floor).abs() * _stepsPerFloor;
      return;
    }
    _target = null;
    if (_bedX != null) {
      _facesLeft = false;
      _setPose(WalkerPose.sleep);
    } else {
      _rest();
    }
  }

  void _goTo((int, int) target) {
    _target = target;
    _setPose(WalkerPose.walk);
  }

  void _rest() {
    _restSteps = 45 + _random.nextInt(180);
    _setPose(WalkerPose.idle);
  }

  void _setPose(WalkerPose pose) {
    if (pose == _pose) return;
    _pose = pose;
    _poseSteps = 0;
  }

  (int, int) _pickSpot(InnCrowd crowd) {
    // Now and then the innkeeper stretches their legs.
    if (id == InnCrowd.innkeeperId && _x != InnLayout.deskX) {
      return (0, InnLayout.deskX);
    }
    const tries = 6;
    final areas = [
      for (final area in AreaId.values)
        if (_areas.contains(area)) area,
    ];
    late (int, int) spot;
    for (var i = 0; i < tries; i++) {
      final area = areas[_random.nextInt(areas.length)];
      const width = InnLayout.roomWidth - 2 * InnLayout.wallGap;
      var x =
          InnLayout.originOf(area).$1 +
          InnLayout.wallGap +
          _random.nextInt(width + 1);
      // The desk belongs to the innkeeper.
      if (id != InnCrowd.innkeeperId &&
          area == AreaId.lobby &&
          (x - InnLayout.deskX).abs() < InnLayout.deskRoom) {
        x =
            InnLayout.deskX +
            (x < InnLayout.deskX ? -1 : 1) * InnLayout.deskRoom;
      }
      spot = (InnLayout.floorOf(area), x);
      if (crowd._isFree(spot, this)) break;
    }
    return spot;
  }
}

/// Moves the innkeeper and the guests. The same seed always gives the same
/// strolls.
class InnCrowd {
  new({required this.seed});

  static const innkeeperId = 'innkeeper';

  final int seed;
  List<InnWalker> _walkers = const [];

  /// The innkeeper comes first.
  List<InnWalker> get walkers => _walkers;

  /// Follows a change of the inn, its guests or the time. Whoever stays goes on
  /// from where they are.
  void update(InnSceneState state, {required bool isNight}) {
    final areas = InnLayout.walkableAreas(state.inn);
    final beds = isNight && areas.contains(AreaId.bedrooms)
        ? InnLayout.bedXs
        : const <int>[];
    final known = {for (final walker in _walkers) walker.id: walker};
    final isFirst = known.isEmpty;

    var arrivals = 0;
    final next = <InnWalker>[];
    void add(String id, Set<AreaId> areas, int? bedX) {
      final walker = known[id];
      if (walker != null) {
        next.add(walker.._plan(areas, bedX));
        return;
      }
      final guest = InnWalker._(id, seed)
        .._areas = areas
        .._bedX = bedX;
      if (isFirst) {
        guest._place(this);
      } else {
        guest._enter(this, arrivals++);
      }
      next.add(guest);
      // The next one looks for a free spot, so they must see this one.
      _walkers = [..._walkers, guest];
    }

    // Somebody has to mind the desk, even in a wrecked lobby.
    add(innkeeperId, const {AreaId.lobby}, null);
    for (final (index, id) in state.guestIds.indexed) {
      add(id, areas, index < beds.length ? beds[index] : null);
    }
    _walkers = List.unmodifiable(next);
  }

  /// Puts everyone where they are going right away, for when nothing moves.
  void settle() {
    for (final walker in _walkers) {
      walker._settle(this);
    }
  }

  void step() {
    for (final walker in _walkers) {
      walker._step(this);
    }
  }

  bool _isFree((int, int) spot, InnWalker asking) {
    const elbowRoom = 20;
    final (floor, x) = spot;
    return !_walkers.any((other) {
      if (identical(other, asking)) return false;
      final (otherFloor, otherX) = other._target ?? (other._floor, other._x);
      return otherFloor == floor && (otherX - x).abs() < elbowRoom;
    });
  }
}
