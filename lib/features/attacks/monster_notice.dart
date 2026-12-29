import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/attacks/attacks_strings.dart';
import 'package:night_inn/features/attacks/monster_portrait.dart';
import 'package:night_inn/features/attacks/monster_providers.dart';

/// Says which monsters are in the inn right now, or nothing if there are none.
/// Offers no repair, because that would keep the user up.
class MonsterNotice extends ConsumerWidget {
  const new({this.margin = EdgeInsets.zero, super.key});

  /// Around the notice, and gone together with it.
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attacks = ref.watch(currentAttacksProvider);
    if (attacks.isEmpty) return const SizedBox();
    final latest = attacks.last;
    final kinds = {for (final attack in attacks) attack.monster};
    return Padding(
      padding: margin,
      child: Semantics(
        container: true,
        liveRegion: true,
        child: PixelPanel(
          padding: EdgeInsets.zero,
          child: PixelRowContent(
            leading: MonsterPortrait(latest.monster),
            title: kinds.length == 1
                ? AttacksStrings.loose(latest.monster, latest.area)
                : AttacksStrings.manyLoose(kinds.length),
            subtitle: AttacksStrings.goToBed,
          ),
        ),
      ),
    );
  }
}
