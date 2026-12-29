import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/inn/inn.dart';
import 'package:night_inn/features/paywall/paywall.dart';

/// Puts the pieces of every pack that the user has bought in storage, once
/// each. Runs from the start of the app.
///
/// A pack can arrive at any time, such as when a late payment is through. And
/// when the user puts a backup in place of their inn, that one may not have
/// the pieces yet. So this looks again after each change of either.
///
/// Pieces are never taken away, not even after a refund.
final packKeeperProvider = Provider<void>((ref) {
  void look() => unawaited(_deliver(ref));
  ref
    ..listen(entitlementsProvider, (_, _) => look(), fireImmediately: true)
    ..listen(innDecorationsProvider, (_, _) => look());
});

Future<void> _deliver(Ref ref) async {
  final packIds = ref.read(entitlementsProvider).value?.packIds;
  if (packIds == null || packIds.isEmpty) return;
  // After the first wait `ref` may be gone, because the app can close.
  final database = ref.read(databaseProvider);
  final decorations = ref.read(decorationRepositoryProvider);
  final catalog = await ref.read(decorationCatalogProvider.future);
  final pieces = [
    for (final packId in packIds)
      for (final item in catalog.inPack(packId))
        OwnedDecoration(id: 'pack-${item.id}', decorationId: item.id),
  ];
  // In one transaction, so that a piece which the user has just placed is not
  // put back in storage.
  await database.transaction(() async {
    final owned = {for (final piece in await decorations.load()) piece.id};
    for (final piece in pieces) {
      if (!owned.contains(piece.id)) await decorations.save(piece);
    }
  });
}
