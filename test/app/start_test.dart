import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/app/first_inn.dart';
import 'package:night_inn/app/night_inn_app.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/settings/settings_screen.dart';

import '../support/app_harness.dart';

void main() {
  test('the first start opens an inn', () async {
    final container = await createTestContainer();
    await container.read(firstInnProvider.future);

    final inn = await container.read(innRepositoryProvider).load();
    expect(inn, Inn.fresh(id: inn!.id, name: 'Night Inn', seed: 7));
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

    expect(reported, contains(error));
  });

  testWidgets('a startup provider opens a screen before the first frame', (
    tester,
  ) async {
    final container = await createTestContainer(
      startup: [Provider((ref) => ref.read(routerProvider).go('/settings'))],
    );
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const NightInnApp(),
      ),
    );
    await tester.pump();
    expect(find.byType(SettingsScreen), findsOneWidget);
  });

  testWidgets('a startup provider opens a screen later', (tester) async {
    final stopped = StreamController<void>();
    addTearDown(stopped.close);
    final container = await createTestContainer(
      startup: [
        Provider<void>((ref) {
          final router = ref.read(routerProvider);
          final alarm = stopped.stream.listen((_) => router.go('/settings'));
          ref.onDispose(alarm.cancel);
        }),
      ],
    );
    await pumpApp(tester, container);
    expect(find.byType(SettingsScreen), findsNothing);

    stopped.add(null);
    await tester.pump();
    await tester.pump();
    expect(find.byType(SettingsScreen), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pump();
    await tester.pump();
    expect(find.byType(HomeScreen), findsOneWidget);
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
