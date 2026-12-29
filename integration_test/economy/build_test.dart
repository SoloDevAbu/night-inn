import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/main.dart' as app;

/// Covers the real content file, art and database, from the home screen to a
/// decorated kitchen.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('opens the kitchen and decorates it', (tester) async {
    Future<void> waitFor(Finder finder) async {
      for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(finder, findsWidgets);
    }

    Future<void> tap(Finder finder) async {
      await waitFor(finder);
      await tester.ensureVisible(finder.last);
      await tester.pump();
      await tester.tap(finder.last);
      await tester.pump(const Duration(milliseconds: 500));
    }

    Future<void> scrollTo(Finder finder) async {
      await tester.scrollUntilVisible(
        finder,
        200,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.pump();
    }

    // The welcome has a test of its own.
    await (await SettingsStore.open()).write('onboarding.done', true);
    await app.main();
    await waitFor(find.byType(HomeScreen));
    final container = ProviderScope.containerOf(
      tester.element(find.byType(HomeScreen)),
    );
    // What a few good nights pay.
    await container
        .read(walletRepositoryProvider)
        .pay(
          CoinEntry(
            id: 'night-test',
            amount: 200,
            reason: CoinReason.night,
            at: container.read(clockProvider)(),
          ),
        );

    await tap(find.text(buildHomeAction.label));
    await waitFor(find.text('200 coins'));
    await scrollTo(find.text('Open for 150 coins'));
    await tap(find.text('Open for 150 coins'));
    // Once more, in the dialog that asks.
    await tap(find.text('Open for 150 coins'));
    await tap(find.text('Lovely'));

    await tap(find.text('Decorate the kitchen'));
    await tap(find.text('Decoration shop'));
    await scrollTo(find.text('Potted Fern'));
    await tap(find.text('Potted Fern'));
    await tap(find.text('Buy for 25 coins'));
    await tap(find.text('Put it here'));
    await waitFor(find.text('In this room'));

    final inn = await container.read(innRepositoryProvider).load();
    expect(inn!.isOpen(AreaId.kitchen), isTrue);
    final owned = await container.read(decorationRepositoryProvider).load();
    expect(owned.single.placement!.area, AreaId.kitchen);
    expect(await container.read(walletRepositoryProvider).load(), Wallet(25));
    expect(tester.takeException(), isNull);
  });
}
