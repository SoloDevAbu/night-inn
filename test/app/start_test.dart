import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/app/first_inn.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/inn/inn.dart';

import '../support/app_harness.dart';

void main() {
  test('the first start opens an inn', () async {
    final container = await createTestContainer();
    await container.read(firstInnProvider.future);

    expect(
      await container.read(innRepositoryProvider).load(),
      Inn.fresh(id: 'id-1', name: 'Night Inn', seed: 7),
    );
  });

  test('a later start keeps the inn', () async {
    final container = await createTestContainer();
    await container.read(firstInnProvider.future);
    final inns = container.read(innRepositoryProvider);
    final saved = await inns.change((inn) => inn.rename('Bat Towers'));

    container.invalidate(firstInnProvider);
    await container.read(firstInnProvider.future);

    expect(await inns.load(), saved);
  });

  test('an error in a provider is reported', () async {
    final reported = <Object>[];
    final before = FlutterError.onError;
    FlutterError.onError = (details) => reported.add(details.exception);
    addTearDown(() => FlutterError.onError = before);
    final container = await createTestContainer();
    // An Error, because Riverpod tries again after an Exception.
    final error = StateError('no inn');
    final failing = FutureProvider<void>((_) async => throw error);

    await expectLater(container.read(failing.future), throwsStateError);

    expect(reported, [error]);
  });

  test('ids and seeds differ', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final newId = container.read(newIdProvider);
    final newSeed = container.read(newSeedProvider);

    expect({for (var i = 0; i < 20; i++) newId()}, hasLength(20));
    expect({for (var i = 0; i < 20; i++) newSeed()}.length, greaterThan(15));
    expect(container.read(clockProvider)().isUtc, isTrue);
  });
}
