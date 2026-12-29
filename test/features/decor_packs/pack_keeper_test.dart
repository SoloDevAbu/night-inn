import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/entitlement/entitlements.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/paywall/fake_store.dart';

import 'support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> wait() async {
    for (var i = 0; i < 30; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  Future<ProviderContainer> start() async {
    final container = await startPacks(FakeStore(now: () => now));
    await wait();
    return container;
  }

  Future<void> own(ProviderContainer container, Set<String> packIds) async {
    await container
        .read(entitlementRepositoryProvider)
        .save(Entitlements(checkedAt: now, packIds: packIds));
    await wait();
  }

  Future<List<OwnedDecoration>> owned(ProviderContainer container) =>
      container.read(decorationRepositoryProvider).load();

  test('puts the pieces of a pack in storage, once', () async {
    final container = await start();
    expect(await owned(container), isEmpty);
    await own(container, {'midnight_library'});
    final pieces = await owned(container);
    expect(
      {for (final piece in pieces) piece.decorationId},
      {
        'library_ladder',
        'writing_desk',
        'owl_lamp',
        'book_tower',
        'star_map',
        'floating_books',
      },
    );
    expect(pieces.map((piece) => piece.placement), everyElement(isNull));

    await own(container, {'midnight_library', 'phantom_carnival'});
    expect(await owned(container), hasLength(12));
  });

  test('leaves a piece where the user has put it', () async {
    final container = await start();
    await own(container, {'midnight_library'});
    final lamp = (await owned(container))
        .singleWhere((piece) => piece.decorationId == 'owl_lamp')
        .placeAt(const Placement(area: AreaId.lobby, x: 1, y: 4));
    await container.read(decorationRepositoryProvider).save(lamp);
    await wait();
    // The store says it again, as it does each time the app opens.
    await own(container, {'midnight_library'});
    expect(await owned(container), hasLength(6));
    expect(await owned(container), contains(lamp));
  });

  test('takes nothing away after a refund', () async {
    final container = await start();
    await own(container, {'midnight_library'});
    await own(container, {});
    expect(await owned(container), hasLength(6));
  });

  test(
    'delivers again when a backup without the pieces replaces the inn',
    () async {
      final container = await start();
      await own(container, {'midnight_library'});
      final database = container.read(databaseProvider);
      await database.delete(database.ownedDecorations).go();
      await wait();
      expect(await owned(container), hasLength(6));
    },
  );

  test('ignores a pack from a newer version of the app', () async {
    final container = await start();
    await own(container, {'from_the_future'});
    expect(await owned(container), isEmpty);
  });
}
