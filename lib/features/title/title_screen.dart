import 'package:flutter/widgets.dart';
import 'package:night_inn/design/pixel_frames.dart';
import 'package:night_inn/features/title/title_scene_painter.dart';

class TitleScreen extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Night Inn. A small haunted inn under a starry sky.',
      image: true,
      child: RepaintBoundary(
        child: PixelFrames(
          count: TitleScenePainter.frameCount,
          frameTime: const Duration(milliseconds: 600),
          builder: (context, frame) => CustomPaint(
            size: Size.infinite,
            painter: TitleScenePainter(
              frame: frame,
              devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
            ),
          ),
        ),
      ),
    );
  }
}
