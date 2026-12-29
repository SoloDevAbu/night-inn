import 'package:flame/components.dart' show Component;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/attacks/monster_notice.dart';
import 'package:night_inn/features/attacks/monster_providers.dart';
import 'package:night_inn/game/monsters/monster_layer.dart';

/// Puts tonight's monsters into the user's inn, with a notice above it.
class MonsterWatch extends ConsumerStatefulWidget {
  const new({required this.builder, super.key});

  /// Builds the inn with these additional layers.
  final Widget Function(List<Component> Function() layers) builder;

  @override
  ConsumerState<MonsterWatch> createState() => _MonsterWatchState();
}

class _MonsterWatchState extends ConsumerState<MonsterWatch> {
  final ValueNotifier<MonsterScene> _scene = ValueNotifier(MonsterScene());

  // The same function each time, although the inn asks only once.
  List<Component> _layers() => [MonsterLayer(_scene)];

  @override
  void dispose() {
    _scene.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final attacks = ref.watch(currentAttacksProvider);
    // Monsters that are on their way out still need their picture.
    final needsSheet = attacks.isNotEmpty || _scene.value.sheet != null;
    final scene = MonsterScene(
      sheet: needsSheet ? ref.watch(monsterSheetProvider).value : null,
      attacks: attacks,
      isStill: MediaQuery.disableAnimationsOf(context),
    );
    _scene.value = scene;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.builder(_layers),
        // With large text on a small phone it scrolls, so that the inn stays in
        // sight.
        const Align(
          alignment: Alignment.topCenter,
          child: FractionallySizedBox(
            heightFactor: 0.5,
            alignment: Alignment.topCenter,
            child: SafeArea(
              bottom: false,
              child: Align(
                alignment: Alignment.topCenter,
                child: ScrollConfiguration(
                  behavior: PixelScrollBehavior(),
                  child: SingleChildScrollView(
                    child: MonsterNotice.brief(
                      margin: EdgeInsets.all(PixelMetrics.gapSmall),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
