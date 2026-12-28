import '../art.dart';
import '../colors.dart';
import '../sheet.dart';

const dollWidth = 24;
const dollHeight = 32;

enum DollAction {
  idle(frames: 4, frameMs: 280),
  walk(frames: 4, frameMs: 150),
  sleep(frames: 2, frameMs: 900);

  new({required this.frames, required this.frameMs});

  final int frames;
  final int frameMs;
}

/// One frame of a character. The drawing goes on two layers: [feet], which stay
/// on the floor, and [body], which moves up and down with the breath or step.
///
/// Leave the outermost pixels free for the outline.
class Doll {
  new(this.action, this.frame);

  final DollAction action;
  final int frame;

  final Art feet = Art(dollWidth, dollHeight);
  final Art body = Art(dollWidth, dollHeight);

  /// Set by characters that hover instead of walking.
  bool floats = false;

  /// A second, shining outline for the most special guests.
  int? glow;

  bool get asleep => action == DollAction.sleep;
  bool get walking => action == DollAction.walk;

  /// 0, 1, 1, 0: for things that flutter, drip or swing.
  int get sway => frame == 1 || frame == 2 ? 1 : 0;

  /// Alternates every frame.
  int get beat => frame % 2;

  int get _bob => switch (action) {
    DollAction.idle ||
    DollAction.walk when floats => const [0, -1, -2, -1][frame],
    DollAction.idle => const [0, 0, 1, 1][frame],
    DollAction.walk => const [0, -1, 0, -1][frame],
    DollAction.sleep => frame,
  };

  /// Two eyes, which close when asleep.
  void eyes(int left, int right, int y, {int color = Ink.outline}) {
    for (final x in [left, right]) {
      if (asleep) {
        body.rect(x - 1, y + 1, 3, 1, color);
      } else {
        body.rect(x, y, 1, 2, color);
      }
    }
  }

  /// Two large eyes with a glint, 2 wide and 3 high.
  void bigEyes(int left, int right, int y, {int color = Ink.outline}) {
    for (final x in [left, right]) {
      if (asleep) {
        body
          ..rect(x, y + 2, 2, 1, color)
          ..px(x - 1, y + 1, color)
          ..px(x + 2, y + 1, color);
      } else {
        body
          ..rect(x, y, 2, 3, color)
          ..px(x, y, Ink.gray[6]);
      }
    }
  }

  void blush(int left, int right, int y) => body
    ..rect(left, y, 2, 1, Ink.rose[5])
    ..rect(right, y, 2, 1, Ink.rose[5]);

  /// Two legs from [top] down to the floor. They take turns when walking.
  void legs(
    int left,
    int right,
    int top,
    Tone leg,
    Tone shoe, {
    int width = 3,
    int shoeHeight = 2,
  }) {
    for (final (index, x) in [left, right].indexed) {
      final lifted = walking && frame == (index == 0 ? 1 : 3);
      final forward = !walking || frame.isEven
          ? 0
          : lifted
          ? 1
          : -1;
      final bottom = lifted ? 28 : 30;
      feet
        ..rect(x + forward, top, width, bottom - top, leg.mid)
        ..rect(x + forward + width - 1, top, 1, bottom - top, leg.dark)
        ..box(
          x + forward,
          bottom - shoeHeight + 1,
          width + 1,
          shoeHeight,
          shoe,
        );
    }
  }

  Art render() {
    final a = Art(dollWidth, dollHeight)
      ..draw(feet, 0, 0)
      ..draw(body, 0, _bob)
      ..outline(Ink.outline);
    if (glow case final glow?) a.outline(glow);
    return a;
  }
}

typedef DrawDoll = void Function(Doll doll);

/// The row where a sleeper's head begins.
const _sleepTop = 1;

/// The idle, walk and sleep sprites of one character.
List<Sprite> dollSprites(String id, DrawDoll draw) => [
  for (final action in DollAction.values)
    Sprite('${id}_${action.name}', [
      for (var frame = 0; frame < action.frames; frame++)
        _finish(draw, action, frame),
    ], frameMs: action.frameMs),
];

Art _finish(DrawDoll draw, DollAction action, int frame) {
  final doll = Doll(action, frame);
  draw(doll);
  final art = doll.render();
  if (action != DollAction.sleep) return art;
  // Lifted so that a small guest's face shows above the blanket. The first
  // frame decides, or else the breathing would be lost.
  final first = Doll(action, 0);
  draw(first);
  return Art(dollWidth, dollHeight)
    ..draw(art, 0, _sleepTop - first.render().top);
}

// Bodies that several guests share.

/// A sheet ghost with a waving hem, 16 wide.
void ghostBody(Doll d, Tone tone, {int top = 5, int bottom = 28, int x = 4}) {
  d
    ..floats = true
    ..body.form(tone, (m) {
      m
        ..oval(x, top, 16, 16, 1)
        ..rect(x, top + 8, 16, bottom - top - 10, 1);
      for (var i = 0; i < 4; i++) {
        final long = (i + d.sway).isEven;
        m.rect(x + i * 4, bottom - 3, long ? 4 : 3, long ? 4 : 2, 1);
      }
    }, shade: 2);
}

/// A skull, 10 wide and 10 high.
void skull(Doll d, int x, int y) {
  d.body
    ..ball(x, y, 10, 8, Tones.bone)
    ..box(x + 2, y + 6, 6, 4, Tones.bone)
    ..rect(x + 3, y + 8, 1, 2, Ink.wood[3])
    ..rect(x + 5, y + 8, 1, 2, Ink.wood[3])
    ..px(x + 5, y + 6, Ink.wood[2]);
  if (d.asleep) {
    d.body
      ..rect(x + 2, y + 5, 2, 1, Ink.outline)
      ..rect(x + 6, y + 5, 2, 1, Ink.outline);
  } else {
    d.body
      ..rect(x + 2, y + 3, 2, 3, Ink.outline)
      ..rect(x + 6, y + 3, 2, 3, Ink.outline);
  }
}

/// A round head with a plain face, 12 wide and 11 high.
void head(Doll d, int x, int y, Tone skin) {
  d.body.ball(x, y, 12, 11, skin);
  d
    ..eyes(x + 4, x + 8, y + 5)
    ..blush(x + 2, x + 9, y + 8);
}

/// A coat or dress that widens to the floor.
void gown(Doll d, int top, int bottom, Tone tone, {int flare = 4}) {
  d.body.shape(
    [(8, top), (16, top), (16 + flare, bottom), (8 - flare, bottom)],
    tone,
    shade: 2,
  );
}

/// Two arms hanging from the shoulders, with hands.
void arms(
  Doll d,
  int left,
  int right,
  int y,
  Tone sleeve,
  Tone hand, {
  int length = 6,
}) {
  final swing = d.walking ? d.sway : 0;
  d.body
    ..box(left, y, 3, length, sleeve)
    ..rect(left, y + length - swing, 3, 2, hand.mid)
    ..box(right, y, 3, length, sleeve)
    ..rect(right, y + length - 1 + swing, 3, 2, hand.mid);
}

void bowTie(Art a, int x, int y, int color) => a
  ..rect(x - 3, y - 1, 2, 3, color)
  ..rect(x + 2, y - 1, 2, 3, color)
  ..rect(x - 1, y, 3, 1, Ink.outline);
