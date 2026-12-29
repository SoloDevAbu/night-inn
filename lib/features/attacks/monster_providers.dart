import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';

/// The pictures of the monsters. Loaded when the first one comes, and kept,
/// because the inn on the home screen is always there.
final monsterSheetProvider = FutureProvider<PixelSpriteSheet>(
  (ref) async {
    final sheet = await PixelSpriteSheet.load('assets/sprites/monsters.json');
    ref.onDispose(sheet.dispose);
    return sheet;
  },
  // The files are part of the app, so another try would fail as well.
  retry: (_, _) => null,
);

final StreamProvider<String?> _openNightIdProvider =
    StreamProvider.autoDispose<String?>(
      (ref) => ref
          .watch(nightRepositoryProvider)
          .watchOpen()
          .map((night) => night?.id)
          .distinct(),
    );

/// The monsters that came during a night, in order.
final StreamProviderFamily<List<MonsterAttack>, String> nightAttacksProvider =
    StreamProvider.autoDispose.family<List<MonsterAttack>, String>(
      (ref, nightId) =>
          ref.watch(nightRepositoryProvider).watchAttacks(nightId),
    );

/// The monsters that are in the inn now. They leave when the night ends.
final Provider<List<MonsterAttack>> currentAttacksProvider =
    Provider.autoDispose<List<MonsterAttack>>((ref) {
      final nightId = ref.watch(_openNightIdProvider).value;
      if (nightId == null) return const [];
      return ref.watch(nightAttacksProvider(nightId)).value ?? const [];
    });
