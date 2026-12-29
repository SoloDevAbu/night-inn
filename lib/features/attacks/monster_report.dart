import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/night/night_result.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/balance/balance.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/attacks/attacks_strings.dart';
import 'package:night_inn/features/attacks/monster_portrait.dart';
import 'package:night_inn/features/attacks/monster_providers.dart';
import 'package:night_inn/features/economy/economy.dart';

/// The part of the morning that says which monsters came.
Widget attacksMorningPart(NightRecord record) => MonsterReport(record);

/// Who wrecked what during a night, and the way to repair it.
class MonsterReport extends ConsumerWidget {
  const new(this.record, {super.key});

  final NightRecord record;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final attacks = ref.watch(nightAttacksProvider(record.night.id)).value;
    // Settling still sends the last monsters.
    if (attacks == null || (attacks.isEmpty && record.result == null)) {
      return const SizedBox();
    }
    return PixelPanel(
      title: AttacksStrings.title,
      child: attacks.isEmpty
          ? const PixelText(AttacksStrings.none)
          : _Attacks(attacks),
    );
  }
}

class _Attacks extends ConsumerWidget {
  const new(this.attacks);

  final List<MonsterAttack> attacks;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // One row for each kind, or a very bad night would fill many screens.
    final wreckedBy = <MonsterKind, Set<AreaId>>{};
    for (final attack in attacks) {
      final areas = wreckedBy.putIfAbsent(attack.monster, () => {});
      if (attack.damage > 0) areas.add(attack.area);
    }
    final wrecked = {for (final areas in wreckedBy.values) ...areas};
    final damage = attacks.fold(0, (total, attack) => total + attack.damage);
    final inn = ref.watch(innProvider).value;
    final isRepaired =
        inn != null &&
        wrecked.every((area) => (inn.areas[area]?.damage ?? 0) == 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final MapEntry(key: kind, value: areas) in wreckedBy.entries)
          MergeSemantics(
            child: PixelRowContent(
              leading: MonsterPortrait(kind),
              title: AttacksStrings.name(kind),
              subtitle: [
                AttacksStrings.deed(kind),
                if (areas.isEmpty)
                  AttacksStrings.onlyNoise
                else
                  AttacksStrings.wrecked(areas),
              ].join(' '),
            ),
          ),
        if (damage >= Balance.maxNightDamage) ...[
          const SizedBox(height: PixelMetrics.gapSmall),
          const PixelText(AttacksStrings.limit, color: NightPalette.textMuted),
        ],
        if (wrecked.isNotEmpty && inn != null) ...[
          const SizedBox(height: PixelMetrics.gap),
          if (isRepaired)
            const PixelText(AttacksStrings.repaired)
          else
            PixelButton(
              label: AttacksStrings.repair,
              onPressed: () => context.push(buildLocation),
            ),
        ],
      ],
    );
  }
}
