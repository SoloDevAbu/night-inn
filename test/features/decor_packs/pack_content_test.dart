import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/decor_packs/decor_pack.dart';
import 'package:night_inn/features/decor_packs/pack_providers.dart';
import 'package:night_inn/features/economy/economy.dart';

import '../economy/support.dart';
import 'support.dart';

void main() {
  final catalog = readCatalog();
  final packs = readPacks();

  test('the app finds the files', () async {
    TestWidgetsFlutterBinding.ensureInitialized();
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(await container.read(decorPacksProvider.future), packs);
    expect(
      (await container.read(decorationCatalogProvider.future)).items,
      catalog.items,
    );
  });

  test('every piece that costs no coins is in a pack that is sold', () {
    expect(
      {for (final pack in packs) ...pack.items},
      {
        for (final item in catalog.items)
          if (item.decoration.packId != null) item,
      },
    );
  });

  test('every pack has the six pieces that the screen promises', () {
    for (final pack in packs) {
      expect(pack.items, hasLength(6), reason: pack.id);
    }
  });

  test('nobody pays for a piece that needs a closed room', () {
    for (final pack in packs) {
      for (final item in pack.items) {
        expect(item.decoration.areas, contains(AreaId.lobby), reason: item.id);
      }
    }
  });

  test('ids work in Google Play and on our server', () {
    expect({for (final pack in packs) pack.id}, hasLength(packs.length));
    for (final pack in packs) {
      // Play product ids, with pack_ in front. Our server allows more.
      expect(pack.id, matches(RegExp(r'^[a-z][a-z0-9_]{0,63}$')));
    }
  });

  test('texts do not give away the secret basement', () {
    for (final pack in packs) {
      for (final text in [
        pack.name,
        pack.story,
        for (final item in pack.items) ...[item.name, item.look],
      ]) {
        expect(text.trim(), text);
        expect(text, isNotEmpty);
        expect(text.toLowerCase(), isNot(contains('basement')));
      }
    }
  });

  test('names what is wrong with a file', () {
    const good = {'id': 'midnight_library', 'name': 'A', 'story': 'B'};
    List<DecorPack> parse(Object? json) =>
        DecorPack.parseAll(jsonEncode(json), catalog);
    expect(
      parse({
        'packs': [good],
      }).single.items,
      hasLength(6),
    );
    expect(() => parse(<Object>[]), throwsFormatException);
    for (final wrong in [
      {...good, 'id': 'no_such_pack'},
      {...good, 'story': null},
    ]) {
      expect(
        () => parse({
          'packs': [wrong],
        }),
        throwsFormatException,
      );
    }
  });
}
