import 'dart:math' as math;
import 'dart:ui';

import 'package:flame/components.dart' show Vector2;
import 'package:flutter/foundation.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/features/share/reveal.dart';
import 'package:night_inn/features/share/reveal_card.dart';
import 'package:night_inn/features/share/share_strings.dart';
import 'package:night_inn/features/sleep/sleep.dart';
import 'package:night_inn/game/inn/day_phase.dart';
import 'package:night_inn/game/inn/inn_crowd.dart';
import 'package:night_inn/game/inn/inn_game.dart';
import 'package:night_inn/game/inn/inn_layout.dart';
import 'package:night_inn/game/inn/inn_scene_state.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';
import 'package:night_inn/game/monsters/monster_layer.dart';

/// The pictures that a reveal is made of. They belong to whoever loaded them.
typedef RevealArt = ({InnSprites inn, PixelSpriteSheet monsters});

/// A part of the video: who and what is there, and what the card says.
class _Shot {
  const new({
    required this.frames,
    required this.phase,
    required this.guestIds,
    required this.card,
    this.attacks = const [],
    this.area = AreaId.lobby,
  });

  final int frames;
  final DayPhase phase;
  final List<String> guestIds;
  final RevealCard card;
  final List<MonsterAttack> attacks;

  /// What the camera looks at.
  final AreaId area;
}

/// Plays a [Reveal] frame by frame: the night, the monsters, the dawn, everyone
/// who came and what the user said, if they added that. Or, for an image, holds
/// one picture with all of it.
///
/// Sizes are art pixels.
class RevealStage {
  new _(this._shots, this._game, this._monsters, this._title, this.talkStart);

  static const width = 180;
  static const height = 320;

  /// The game moves this often too.
  static final int framesPerSecond = (1000 / InnGame.tickTime.inMilliseconds)
      .round();

  static const _margin = 4;
  static const int _cardWidth = width - 2 * _margin;

  /// Fits the biggest portrait. Cards with more to say are higher, and the
  /// camera moves so that they never cover the inn.
  static const _lowestCard = 76;

  /// One minute at most, whatever a clip claims to be.
  static const Duration _longestTalk = Duration(seconds: 60);

  final List<_Shot> _shots;
  final InnGame _game;
  final ValueNotifier<MonsterScene> _monsters;
  final RevealCard? _title;

  /// When the clip starts to play. Null if there is none.
  final Duration? talkStart;

  int _frame = 0;
  int _shot = 0;
  int _frameInShot = 0;

  /// How many frames there are.
  late final int frames = _shots.fold(0, (sum, shot) => sum + shot.frames);

  int get frame => _frame;

  static Future<RevealStage> film(Reveal reveal, RevealArt art) =>
      _build(reveal, art, (cards) => _filmShots(reveal, art, cards));

  static Future<RevealStage> still(Reveal reveal, RevealArt art) =>
      _build(reveal, art, (cards) => _stillShots(reveal, art, cards));

  static Future<RevealStage> _build(
    Reveal reveal,
    RevealArt art,
    Future<(List<_Shot>, Duration?)> Function(_Cards cards) plan,
  ) async {
    final cards = _Cards();
    RevealCard? title;
    try {
      final (shots, talkStart) = await plan(cards);
      final isStill = shots.length == 1;
      if (isStill) {
        title = await RevealCard.make(
          width: _cardWidth,
          lines: [headline(reveal.inn.name)],
        );
      }
      final monsters = ValueNotifier(MonsterScene(sheet: art.monsters));
      final game = InnGame(
        sprites: art.inn,
        state: _sceneOf(reveal, shots.first),
        phase: shots.first.phase,
        isStill: isStill,
      )..onGameResize(Vector2(width.toDouble(), height.toDouble()));
      // A widget would call this, and nothing public does the same.
      // ignore: invalid_use_of_internal_member
      await game.load();
      await game.world.add(MonsterLayer(monsters));
      game
        ..mount()
        ..update(0);
      return RevealStage._(shots, game, monsters, title, talkStart)
        .._reveal = reveal
        .._point();
    } on Object {
      cards.dispose();
      title?.dispose();
      rethrow;
    }
  }

  late final Reveal _reveal;

  static InnSceneState _sceneOf(Reveal reveal, _Shot shot) => InnSceneState(
    inn: reveal.inn,
    decorations: reveal.decorations,
    guestIds: shot.guestIds,
    eventId: reveal.eventId,
  );

  static int _framesIn(Duration time) =>
      (time.inMilliseconds * framesPerSecond / 1000).ceil();

  static Future<(List<_Shot>, Duration?)> _filmShots(
    Reveal reveal,
    RevealArt art,
    _Cards cards,
  ) async {
    const mostArrivals = 4;
    const mostMonsters = 3;
    final others = reveal.othersInHouse.where(art.inn.knows).toList();
    final shots = <_Shot>[
      _Shot(
        frames: _framesIn(const Duration(milliseconds: 2600)),
        phase: DayPhase.night,
        guestIds: others,
        card: await cards.add([
          detail(ShareStrings.oneNight, color: NightPalette.textMuted),
          headline(reveal.inn.name),
        ]),
      ),
    ];

    // Each kind once, where it was last. The other rooms may be locked by now.
    final attacks = {
      for (final attack in reveal.attacks)
        if (reveal.inn.isOpen(attack.area)) attack.monster: attack,
    };
    for (final attack in attacks.values.take(mostMonsters)) {
      shots.add(
        _Shot(
          frames: _framesIn(const Duration(milliseconds: 2400)),
          phase: DayPhase.night,
          guestIds: others,
          attacks: [attack],
          area: attack.area,
          card: await cards.add([
            headline(ShareStrings.uninvited, color: NightPalette.lamp),
            detail(ShareStrings.mess(attack.area)),
          ]),
        ),
      );
    }

    shots.add(
      _Shot(
        frames: _framesIn(const Duration(milliseconds: 2800)),
        phase: DayPhase.dawn,
        guestIds: others,
        card: await cards.add(_outcome(reveal), grade: reveal.grade),
      ),
    );

    final arrived = [...others];
    void welcome(RevealGuest guest) {
      // First, so that they are not the ones left out of a full inn.
      if (art.inn.knows(guest.id)) arrived.insert(0, guest.id);
    }

    for (final guest in reveal.arrivals.take(mostArrivals)) {
      welcome(guest);
      shots.add(
        _Shot(
          frames: _framesIn(const Duration(milliseconds: 2400)),
          phase: DayPhase.dawn,
          guestIds: [...arrived],
          card: await cards.add([
            headline(guest.name),
            detail(
              guest.isNew ? ShareStrings.firstVisit : ShareStrings.backAgain,
              color: guest.isNew ? NightPalette.good : NightPalette.textMuted,
            ),
          ], portrait: _portraitOf(art, guest.id)),
        ),
      );
    }
    reveal.arrivals.skip(mostArrivals).forEach(welcome);
    if (reveal.arrivals.isEmpty) {
      shots.add(
        _Shot(
          frames: _framesIn(const Duration(milliseconds: 2400)),
          phase: DayPhase.dawn,
          guestIds: arrived,
          card: await cards.add([
            detail(ShareStrings.nobody, maxLines: 3),
          ], portrait: _portraitOf(art, null)),
        ),
      );
    }

    Duration? talkStart;
    if (reveal.talk case final talk?) {
      final before = shots.fold(0, (sum, shot) => sum + shot.frames);
      talkStart =
          const Duration(seconds: 1) * (before / framesPerSecond) +
          const Duration(milliseconds: 300);
      final length = talk.length < _longestTalk ? talk.length : _longestTalk;
      shots.add(
        _Shot(
          frames: math.max(
            _framesIn(length + const Duration(milliseconds: 700)),
            // Long enough to read it.
            _framesIn(const Duration(milliseconds: 2400)),
          ),
          phase: DayPhase.dawn,
          guestIds: arrived,
          card: await _talkCard(talk, art, cards),
        ),
      );
    }

    shots.add(
      _Shot(
        frames: _framesIn(const Duration(milliseconds: 2600)),
        phase: DayPhase.day,
        guestIds: arrived,
        card: await cards.add([
          if (reveal.arrivals.isNotEmpty)
            detail(ShareStrings.checkedIn(reveal.arrivals.length)),
          headline(ShareStrings.app),
          detail(ShareStrings.invitation, color: NightPalette.textMuted),
        ]),
      ),
    );
    return (shots, talkStart);
  }

  static Future<(List<_Shot>, Duration?)> _stillShots(
    Reveal reveal,
    RevealArt art,
    _Cards cards,
  ) async {
    const mostPortraits = 6;
    final talk = reveal.talk;
    return (
      [
        _Shot(
          frames: 1,
          phase: DayPhase.dawn,
          guestIds: [
            for (final guest in reveal.arrivals)
              if (art.inn.knows(guest.id)) guest.id,
            ...reveal.othersInHouse.where(art.inn.knows),
          ],
          card: talk == null
              ? await cards.add(
                  [
                    ..._outcome(reveal),
                    detail(
                      ShareStrings.checkedIn(reveal.arrivals.length),
                      color: NightPalette.textMuted,
                    ),
                  ],
                  grade: reveal.grade,
                  cast: [
                    for (final guest in reveal.arrivals.take(mostPortraits))
                      if (art.inn.knows(guest.id)) _portraitOf(art, guest.id),
                  ],
                )
              : await _talkCard(talk, art, cards),
        ),
      ],
      null,
    );
  }

  static List<RevealLine> _outcome(Reveal reveal) => [
    headline(ShareStrings.grade(reveal.grade)),
    if (reveal.timeAsleep case final time?)
      detail(ShareStrings.asleep(formatDuration(time))),
  ];

  static Future<RevealCard> _talkCard(
    RevealTalk talk,
    RevealArt art,
    _Cards cards,
  ) => cards.add(
    [
      detail(
        ShareStrings.heard(talk.speaker ?? ShareStrings.innkeeper),
        color: NightPalette.lamp,
      ),
      detail(
        talk.words.isEmpty ? '...' : ShareStrings.quote(talk.words),
        maxLines: 7,
      ),
    ],
    portrait: _portraitOf(art, talk.speakerId),
    portraitScale: 1,
  );

  /// The innkeeper stands in for nobody, and for a guest without a picture.
  static RevealPortrait _portraitOf(RevealArt art, String? guestId) =>
      guestId != null && art.inn.knows(guestId)
      ? (sheet: art.inn.guests, sprite: '${guestId}_idle')
      : (sheet: art.inn.staff, sprite: '${InnCrowd.innkeeperId}_idle');

  /// Goes one frame on. Starts over after the last one.
  void advance() {
    _frame++;
    _frameInShot++;
    if (_frameInShot == _shots[_shot].frames) {
      _frameInShot = 0;
      _shot++;
      if (_shot == _shots.length) {
        _shot = 0;
        _frame = 0;
      }
      final shot = _shots[_shot];
      _monsters.value = MonsterScene(
        sheet: _monsters.value.sheet,
        attacks: shot.attacks,
      );
      _game.show(_sceneOf(_reveal, shot), shot.phase, isStill: false);
    }
    _game.tick();
    _point();
  }

  /// Moves the camera, from the shot before to this one.
  void _point() {
    final to = _cornerOf(_shots[_shot]);
    final from = _shot == 0 ? to : _cornerOf(_shots[_shot - 1]);
    const flight = 9;
    final t = (_frameInShot / flight).clamp(0.0, 1.0);
    final eased = 1 - math.pow(1 - t, 3).toDouble();
    final corner = Offset.lerp(from, to, eased)!;
    _game.camera.viewfinder.position = Vector2(
      corner.dx.roundToDouble(),
      corner.dy.roundToDouble(),
    );
    _game.redraw();
  }

  /// The ground floor and the bedrooms fit together. The rooms above and below
  /// them need the camera to move.
  static Offset _cornerOf(_Shot shot) {
    final room = InnLayout.rectOf(shot.area);
    final floors = switch (InnLayout.floorOf(shot.area)) {
      1 => 1,
      -2 => -1,
      _ => 0,
    };
    return Offset(
      room.left - (width - InnLayout.roomWidth) / 2,
      InnLayout.groundY -
          (height - _heightOf(shot.card) - _margin) +
          floors * InnLayout.roomHeight.toDouble(),
    );
  }

  static int _heightOf(RevealCard card) => math.max(_lowestCard, card.height);

  /// Draws the current frame, [width] by [height].
  void render(Canvas canvas) {
    final shot = _shots[_shot];
    canvas
      ..save()
      ..clipRect(
        Offset.zero & Size(width.toDouble(), height.toDouble()),
        doAntiAlias: false,
      )
      ..drawColor(_game.phase.sky.first, BlendMode.src);
    _game.render(canvas);
    final elapsed = InnGame.tickTime * _frame;
    shot.card.draw(
      canvas,
      left: _margin,
      bottom: height - _margin,
      width: _cardWidth,
      height: _heightOf(shot.card),
      elapsed: elapsed,
    );
    if (_title case final title?) {
      title.draw(
        canvas,
        left: _margin,
        bottom: _margin + title.height,
        width: _cardWidth,
        height: title.height,
      );
    }
    canvas.restore();
  }

  void dispose() {
    for (final shot in _shots) {
      shot.card.dispose();
    }
    _title?.dispose();
    _game.onRemove();
    _monsters.dispose();
  }
}

/// Makes cards, and remembers them in case a later one fails.
class _Cards {
  final List<RevealCard> _made = [];

  Future<RevealCard> add(
    List<RevealLine> lines, {
    RevealPortrait? portrait,
    List<RevealPortrait> cast = const [],
    NightGrade? grade,
    int portraitScale = 2,
  }) async {
    final card = await RevealCard.make(
      width: RevealStage._cardWidth,
      lines: lines,
      portrait: portrait,
      cast: cast,
      grade: grade,
      portraitScale: portraitScale,
    );
    _made.add(card);
    return card;
  }

  void dispose() {
    for (final card in _made) {
      card.dispose();
    }
  }
}
