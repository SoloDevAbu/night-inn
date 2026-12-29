import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/features/attacks/monster_providers.dart';

/// A monster next to its name. Nothing until the picture is loaded, or if it
/// cannot be: the app reports every provider that fails.
class MonsterPortrait extends ConsumerWidget {
  const new(this.kind, {super.key});

  final MonsterKind kind;

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(monsterSheetProvider).value) {
        final sheet? => PixelSnap(
          child: PixelSprite(sheet: sheet, name: '${kind.name}_idle'),
        ),
        null => const SizedBox(),
      };
}
