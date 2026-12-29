import 'package:night_inn/domain/core/seeded_random.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/game/inn/inn_layout.dart';

/// What a monster is doing. The names match the art, apart from [flee].
enum MonsterPose {
  idle,
  move,
  attack,

  /// Runs out of the inn, with the art of [move].
  flee;

  String get art => this == flee ? move.name : name;
}

/// A monster that makes a scene in one room, one art pixel per step.
class InnMonster {
  new _(MonsterAttack attack) {
    _strike(attack);
  }

  late MonsterAttack _attack;
  late SeededRandom _random;
  late int _x;
  late MonsterPose _pose;
  bool _facesLeft = false;
  int _poseSteps = 0;

  /// Steps until it does something else.
  int _restSteps = 0;
  int _targetX = 0;

  MonsterKind get kind => _attack.monster;
  AreaId get area => _attack.area;
  MonsterPose get pose => _pose;
  bool get facesLeft => _facesLeft;

  /// How many steps the pose has lasted, for its animation.
  int get poseSteps => _poseSteps;

  /// The middle of its feet, as a world position.
  int get x => InnLayout.originOf(area).$1 + _x;
  int get y => InnLayout.originOf(area).$2 + InnLayout.floorY;

  /// Half as wide as the art, so that it stays inside the room.
  static const _margin = 24;
  static const _strikeSteps = 48;
  static const _fleeSpeed = 2;

  /// Appears where [attack] happens and starts wrecking the place.
  void _strike(MonsterAttack attack) {
    _attack = attack;
    _random = SeededRandom.from([...attack.nightId.codeUnits, attack.index]);
    _x = _pickX();
    _facesLeft = _random.chance(50);
    _rage();
  }

  void _rage() {
    _restSteps = _strikeSteps;
    _setPose(MonsterPose.attack);
  }

  /// Heads for the way out: the stairs, or the edge of the room.
  void _flee() {
    if (_pose == MonsterPose.flee) return;
    _targetX = switch (area) {
      AreaId.lobby ||
      AreaId.bedrooms ||
      AreaId.tower ||
      AreaId.basement => InnLayout.stairsX,
      AreaId.kitchen => 0,
      AreaId.garden => InnLayout.roomWidth,
    };
    _setPose(MonsterPose.flee);
  }

  bool get _isGone => _pose == MonsterPose.flee && _x == _targetX;

  void _step() {
    _poseSteps++;
    switch (_pose) {
      case MonsterPose.flee:
        _walk(_fleeSpeed);
      case MonsterPose.move:
        _walk(1);
        if (_x == _targetX) _rest();
      case MonsterPose.idle || MonsterPose.attack:
        if (--_restSteps > 0) return;
        if (_pose == MonsterPose.idle && _random.chance(40)) {
          _rage();
        } else {
          _targetX = _pickX();
          _setPose(MonsterPose.move);
        }
    }
  }

  void _walk(int speed) {
    final left = _targetX - _x;
    if (left == 0) return;
    _facesLeft = left < 0;
    _x += left.clamp(-speed, speed);
  }

  void _rest() {
    _restSteps = 30 + _random.nextInt(60);
    _setPose(MonsterPose.idle);
  }

  int _pickX() =>
      _margin + _random.nextInt(InnLayout.roomWidth - 2 * _margin + 1);

  void _setPose(MonsterPose pose) {
    _pose = pose;
    _poseSteps = 0;
  }
}

/// The monsters in the inn. Each kind is there once, in the room that it
/// attacked last, so that a very bad night does not fill the screen.
class MonsterCast {
  List<InnMonster> _monsters = const [];
  List<InnMonster> get monsters => _monsters;

  /// Follows the [attacks] of the night, in order. Monsters that are not in
  /// there any more run away, or are gone at once if nothing moves.
  void update(List<MonsterAttack> attacks, {required bool isStill}) {
    final latest = {for (final attack in attacks) attack.monster: attack};
    final known = {for (final monster in _monsters) monster.kind: monster};
    for (final MapEntry(key: kind, value: attack) in latest.entries) {
      final monster = known[kind];
      if (monster == null) {
        known[kind] = InnMonster._(attack);
      } else if (monster._attack != attack ||
          monster.pose == MonsterPose.flee) {
        monster._strike(attack);
      }
    }
    for (final monster in known.values) {
      if (!latest.containsKey(monster.kind)) monster._flee();
    }
    _monsters = List.unmodifiable(
      known.values.where(
        (monster) => !isStill || monster.pose != MonsterPose.flee,
      ),
    );
  }

  void step() {
    for (final monster in _monsters) {
      monster._step();
    }
    if (_monsters.any((monster) => monster._isGone)) {
      _monsters = List.unmodifiable(
        _monsters.where((monster) => !monster._isGone),
      );
    }
  }
}
