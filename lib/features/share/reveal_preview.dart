import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/share/reveal.dart';
import 'package:night_inn/features/share/reveal_stage.dart';
import 'package:night_inn/game/inn/inn_game.dart';

/// Shows what would be shared, over and over. Without sound, and as one picture
/// if the user asked for less motion.
class RevealPreview extends StatefulWidget {
  const new({
    required this.reveal,
    required this.art,
    required this.isVideo,
    required this.isPaused,
    required this.semanticLabel,
    super.key,
  });

  final Reveal reveal;
  final RevealArt art;
  final bool isVideo;
  final bool isPaused;
  final String semanticLabel;

  @override
  State<RevealPreview> createState() => _RevealPreviewState();
}

class _RevealPreviewState extends State<RevealPreview> {
  RevealStage? _stage;

  /// Counts what was asked for, because an older stage can be ready later.
  int _asked = 0;
  late bool _moves;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final moves = !MediaQuery.disableAnimationsOf(context);
    if (_asked > 0 && moves == _moves) return;
    _moves = moves;
    unawaited(_build());
  }

  @override
  void didUpdateWidget(RevealPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.reveal != widget.reveal ||
        oldWidget.art != widget.art ||
        oldWidget.isVideo != widget.isVideo) {
      unawaited(_build());
    }
  }

  Future<void> _build() async {
    final asked = ++_asked;
    final RevealStage stage;
    try {
      stage = await (widget.isVideo && _moves
          ? RevealStage.film
          : RevealStage.still)(widget.reveal, widget.art);
    } on Object catch (error, stack) {
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'night_inn',
          context: ErrorDescription('while drawing what can be shared'),
        ),
      );
      return;
    }
    if (!mounted || asked != _asked) return stage.dispose();
    final old = _stage;
    setState(() => _stage = stage);
    // The timer can still move the old one until the new one is built.
    if (old != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
    }
  }

  @override
  void dispose() {
    _stage?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final stage = _stage;
    final ratio = MediaQuery.devicePixelRatioOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        // Whole device pixels for every art pixel, and not taller than half of
        // the screen, so that the choices below can be seen.
        final room = math.min(
          constraints.maxWidth / RevealStage.width,
          MediaQuery.heightOf(context) / 2 / RevealStage.height,
        );
        final scale = math.max(1, (room * ratio).floor()) / ratio;
        return Center(
          child: PixelSnap(
            child: Semantics(
              label: widget.semanticLabel,
              image: true,
              child: SizedBox(
                width: RevealStage.width * scale,
                height: RevealStage.height * scale,
                child: stage == null
                    ? const ColoredBox(color: NightPalette.panelShade)
                    : TickerMode(
                        enabled: !widget.isPaused,
                        child: PixelFrames(
                          count: stage.frames == 1 ? 1 : 2,
                          frameTime: InnGame.tickTime,
                          builder: (_, frame) => _Screen(
                            key: ObjectKey(stage),
                            stage: stage,
                            frame: frame,
                          ),
                        ),
                      ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Moves [stage] along with [frame].
class _Screen extends StatefulWidget {
  const new({required this.stage, required this.frame, super.key});

  final RevealStage stage;
  final ValueListenable<int> frame;

  @override
  State<_Screen> createState() => _ScreenState();
}

class _ScreenState extends State<_Screen> {
  final ValueNotifier<int> _shown = ValueNotifier(0);

  @override
  void initState() {
    super.initState();
    widget.frame.addListener(_advance);
  }

  @override
  void didUpdateWidget(_Screen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.frame == widget.frame) return;
    oldWidget.frame.removeListener(_advance);
    widget.frame.addListener(_advance);
  }

  void _advance() {
    // Going back to the start without motion is not a step.
    if (MediaQuery.disableAnimationsOf(context)) return;
    widget.stage.advance();
    _shown.value++;
  }

  @override
  void dispose() {
    widget.frame.removeListener(_advance);
    _shown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      size: Size.infinite,
      painter: _StagePainter(widget.stage, _shown),
    ),
  );
}

class _StagePainter extends CustomPainter {
  new(this.stage, Listenable frame) : super(repaint: frame);

  final RevealStage stage;

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..save()
      ..scale(size.width / RevealStage.width);
    stage.render(canvas);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_StagePainter oldDelegate) => oldDelegate.stage != stage;
}
