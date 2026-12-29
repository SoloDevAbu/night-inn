import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/attacks/attacks_strings.dart';
import 'package:night_inn/features/attacks/monster_portrait.dart';
import 'package:night_inn/features/attacks/monster_providers.dart';

/// Says which monsters are in the inn right now, or nothing if there are none.
/// Offers no repair, because that would keep the user up.
class MonsterNotice extends ConsumerWidget {
  const new({required this.isMorning, this.margin = EdgeInsets.zero, super.key})
    : _isBrief = false;

  /// Only the news, for a place where the monsters can be seen as well.
  const new brief({this.margin = EdgeInsets.zero, super.key})
    : isMorning = false,
      _isBrief = true;

  final bool _isBrief;

  /// Whether it is time to get up, so that nobody is sent back to bed.
  final bool isMorning;

  /// Around the notice, and gone together with it.
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attacks = ref.watch(currentAttacksProvider);
    if (attacks.isEmpty) return const SizedBox();
    final latest = attacks.last;
    final kinds = {for (final attack in attacks) attack.monster};
    final title = kinds.length == 1
        ? AttacksStrings.loose(latest.monster, latest.area)
        : AttacksStrings.manyLoose(kinds.length);
    return Padding(
      padding: margin,
      child: MergeSemantics(
        child: Semantics(
          liveRegion: true,
          child: PixelPanel(
            padding: _isBrief
                ? const EdgeInsets.all(PixelMetrics.gapSmall)
                : EdgeInsets.zero,
            child: _isBrief
                ? PixelText(
                    title,
                    style: PixelTextStyle.label,
                    textAlign: TextAlign.center,
                  )
                : PixelRowContent(
                    leading: MonsterPortrait(latest.monster),
                    title: title,
                    subtitle: isMorning
                        ? AttacksStrings.leavesSoon
                        : AttacksStrings.goToBed,
                  ),
          ),
        ),
      ),
    );
  }
}
