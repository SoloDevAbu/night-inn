import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/entitlement/entitlements.dart';
import 'package:night_inn/features/decor_packs/decor_packs.dart';
import 'package:night_inn/features/decor_packs/pack_strings.dart';
import 'package:night_inn/features/inn/inn.dart';
import 'package:night_inn/features/paywall/fake_store.dart';
import 'package:night_inn/features/paywall/paywall.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';

import '../../game/inn/support.dart';
import '../../support/app_harness.dart';
import '../economy/support.dart';
import 'support.dart';

void main() {
  late InnSprites sprites;
  setUpAll(() async => sprites = await loadSprites());
  tearDownAll(() => sprites.dispose());

  late FakeStore store;
  setUp(() => store = FakeStore(now: () => now));

  Future<ProviderContainer> open(
    WidgetTester tester, {
    String location = packsLocation,
    bool hasStore = true,
    Set<String> owned = const {},
    Size size = const Size(360, 2000),
    double textScale = 1,
  }) async {
    final container = await startPacks(
      hasStore ? store : null,
      sprites: sprites,
    );
    if (owned.isNotEmpty) {
      store.boughtPacks = owned;
      await container
          .read(entitlementRepositoryProvider)
          .save(Entitlements(checkedAt: now, packIds: owned));
    }
    await pumpApp(
      tester,
      container,
      location: location,
      size: size,
      textScale: textScale,
    );
    await settle(tester);
    return container;
  }

  Finder buy(String pack) =>
      find.bySemanticsLabel('$pack. ${PackStrings.buy(FakeStore.packPrice)}');

  Future<void> waitForToast(WidgetTester tester) =>
      tester.pump(const Duration(seconds: 5));

  int pieces(ProviderContainer container) =>
      container.read(innDecorationsProvider).requireValue.length;

  testWidgets('buys a pack from the shop and decorates with it', (
    tester,
  ) async {
    final container = await open(
      tester,
      location: '/build/decorate/lobby/shop',
    );
    expect(store.log, isEmpty);
    await tester.tap(find.text(PackStrings.title));
    await settle(tester);
    expect(find.textContaining('pretend shop'), findsOneWidget);
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/packs.png'),
    );

    await tester.tap(buy('Phantom Carnival'));
    await settle(tester);
    expect(store.log.last, 'buy phantom_carnival');
    expect(find.text(PackStrings.bought('Phantom Carnival')), findsOneWidget);
    expect(find.text(PackStrings.yours), findsOneWidget);
    expect(buy('Phantom Carnival'), findsNothing);
    expect(buy('Midnight Library'), findsOneWidget);
    expect(pieces(container), 6);
    await waitForToast(tester);

    await tester.tap(find.text(PackStrings.decorate));
    await settle(tester);
    await settle(tester);
    expect(find.text('Carousel Ghost Horse'), findsOneWidget);
    expect(find.text('In storage'), findsOneWidget);
  });

  testWidgets('says nothing when the user changes their mind', (tester) async {
    final container = await open(tester);
    store.nextBuy = const Cancelled();
    await tester.tap(buy('Midnight Library'));
    await settle(tester);
    expect(find.text(PackStrings.yours), findsNothing);
    expect(pieces(container), 0);
    expect(buy('Midnight Library'), findsOneWidget);
  });

  testWidgets('a late payment brings the pack later', (tester) async {
    final container = await open(tester);
    store.nextBuy = const Pending();
    await tester.tap(buy('Midnight Library'));
    await settle(tester);
    expect(find.text(PackStrings.pending('Midnight Library')), findsOneWidget);
    expect(pieces(container), 0);
    await waitForToast(tester);

    store
      ..boughtPacks = {'midnight_library'}
      ..announce(null);
    await settle(tester);
    expect(find.text(PackStrings.yours), findsOneWidget);
    expect(pieces(container), 6);
  });

  testWidgets('is honest when the store takes a purchase but gives nothing', (
    tester,
  ) async {
    await open(tester);
    store.nextBuy = Answer(Entitlements(checkedAt: now));
    await tester.tap(buy('Midnight Library'));
    await settle(tester);
    expect(
      find.text(PaywallStrings.problem(StoreProblem.failed)),
      findsOneWidget,
    );
    await waitForToast(tester);
  });

  testWidgets('restores packs, or says that there are none', (tester) async {
    final container = await open(tester);
    await tester.tap(find.text(PaywallStrings.restore));
    await settle(tester);
    expect(find.text(PackStrings.nothingToRestore), findsOneWidget);
    await waitForToast(tester);

    store.boughtPacks = {'moonlit_greenhouse'};
    await tester.tap(find.text(PaywallStrings.restore));
    await settle(tester);
    expect(find.text(PackStrings.restored), findsOneWidget);
    expect(pieces(container), 6);
    await waitForToast(tester);
  });

  testWidgets('shows the packs without a connection, and tries again', (
    tester,
  ) async {
    store.problem = StoreProblem.offline;
    await open(tester);
    expect(
      find.text(PaywallStrings.problem(StoreProblem.offline)),
      findsOneWidget,
    );
    expect(find.text('Moonflower'), findsOneWidget);
    expect(buy('Midnight Library'), findsNothing);

    store.problem = null;
    await tester.tap(find.text(PaywallStrings.tryAgain));
    await settle(tester);
    expect(buy('Midnight Library'), findsOneWidget);
  });

  testWidgets('a pack that Google Play does not have cannot be bought', (
    tester,
  ) async {
    store.missingPacks = {'midnight_library'};
    await open(tester);
    expect(find.text(PackStrings.notForSale), findsOneWidget);
    expect(buy('Midnight Library'), findsNothing);
    expect(buy('Phantom Carnival'), findsOneWidget);
  });

  testWidgets('asks for no prices once the user has every pack', (
    tester,
  ) async {
    await open(
      tester,
      owned: {'midnight_library', 'phantom_carnival', 'moonlit_greenhouse'},
    );
    expect(find.text(PackStrings.yours), findsNWidgets(3));
    expect(store.log, isEmpty);
  });

  testWidgets('without a store the settings say that nothing is for sale', (
    tester,
  ) async {
    await open(tester, location: '/settings', hasStore: false);
    expect(find.text(PaywallStrings.noStore), findsOneWidget);
    await tester.tap(find.text(PackStrings.title));
    await settle(tester);
    expect(find.text(PackStrings.intro), findsNothing);
  });

  testWidgets('without a store the shop has no link', (tester) async {
    await open(tester, location: '/build/decorate/lobby/shop', hasStore: false);
    expect(find.text(PackStrings.title), findsNothing);
  });

  testWidgets('offers another try when the purchases cannot be read', (
    tester,
  ) async {
    var isBroken = true;
    final container = await startPacks(
      store,
      sprites: sprites,
      overrides: [
        entitlementsProvider.overrideWith(
          (_) => isBroken
              ? Stream.error(StateError('broken'))
              : Stream.value(null),
        ),
      ],
    );
    await pumpApp(
      tester,
      container,
      location: packsLocation,
      size: const Size(360, 2000),
    );
    await settle(tester);
    expect(find.text(PackStrings.failed), findsOneWidget);
    expect(tester.takeException(), isStateError);

    isBroken = false;
    await tester.tap(find.text(PaywallStrings.tryAgain));
    await settle(tester);
    expect(buy('Midnight Library'), findsOneWidget);
  });

  testWidgets('works with large text on a small phone', (tester) async {
    await open(tester, size: const Size(320, 4200), textScale: 2);
    expect(tester.takeException(), isNull);
    expect(find.text('Mouse on a Book Tower'), findsOneWidget);
  });
}
