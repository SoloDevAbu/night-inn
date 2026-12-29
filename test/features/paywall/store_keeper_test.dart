import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/remote/account_keeper.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/domain/entitlement/entitlements.dart';
import 'package:night_inn/features/paywall/coin_purse.dart';
import 'package:night_inn/features/paywall/fake_store.dart';
import 'package:night_inn/features/paywall/plus_providers.dart';
import 'package:night_inn/features/paywall/plus_store.dart';

import 'support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Phone phone;
  setUp(() => phone = Phone());

  void comeBack() {
    TestWidgetsFlutterBinding.instance
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  }

  test('the store hears nothing until the user tries to buy', () async {
    final container = await phone.start();
    comeBack();
    await settle();
    expect(phone.store.log, isEmpty);

    await container.read(storeKeeperProvider).buy(FakeStore.offers.last);
    phone.store.log.clear();
    comeBack();
    await settle();
    expect(phone.store.log, ['open null', 'load']);
  });

  test('a purchase turns Plus on, also after a restart', () async {
    var container = await phone.start();
    container.listen(plusProvider, (_, _) {});
    await settle();
    expect(container.read(plusProvider), isFalse);

    final reply = await container
        .read(storeKeeperProvider)
        .buy(FakeStore.offers.first);
    expect(reply, isA<Answer<Entitlements>>());
    await settle();
    expect(container.read(plusProvider), isTrue);
    expect(
      phone.analytics.sent,
      contains(AnalyticsEvent.subscriptionStarted(PlanKind.trial)),
    );

    phone.store.problem = StoreProblem.offline;
    container = await phone.start(wasUsed: true)
      ..listen(plusProvider, (_, _) {});
    await settle();
    expect(phone.store.log.last, 'open null');
    expect(container.read(plusProvider), isTrue);
  });

  test('without a connection, Plus lasts 3 days longer', () async {
    final container = await phone.start();
    container.listen(plusProvider, (_, _) {});
    await container.read(storeKeeperProvider).buy(FakeStore.offers.first);
    phone.store.problem = StoreProblem.offline;

    for (final (days, isOn) in [(6, true), (9, true), (10, false)]) {
      phone.time = monday.add(Duration(days: days));
      comeBack();
      await settle();
      expect(container.read(plusProvider), isOn, reason: 'after $days days');
    }
  });

  test('a plan that ended in the store ends here at once', () async {
    final container = await phone.start();
    container.listen(plusProvider, (_, _) {});
    await container.read(storeKeeperProvider).buy(FakeStore.offers.first);
    await settle();
    expect(container.read(plusProvider), isTrue);

    phone.time = monday.add(const Duration(hours: 1));
    phone.store.announce(null);
    await settle();
    expect(container.read(plusProvider), isFalse);
  });

  test('a payment that was pending turns Plus on when it arrives', () async {
    final container = await phone.start();
    container.listen(plusProvider, (_, _) {});
    phone.store.nextBuy = const Pending();
    await container.read(storeKeeperProvider).buy(FakeStore.offers.first);
    await settle();
    expect(container.read(plusProvider), isFalse);

    phone.store.announce(phone.plan(PlanKind.yearly, days: 365));
    await settle();
    expect(container.read(plusProvider), isTrue);
  });

  test('an old answer does not replace a newer one', () async {
    final container = await phone.start();
    await container.read(storeKeeperProvider).buy(FakeStore.offers.first);
    final saved = await container.read(entitlementRepositoryProvider).load();

    phone.time = monday.subtract(const Duration(hours: 1));
    phone.store.announce(null);
    await settle();
    expect(await container.read(entitlementRepositoryProvider).load(), saved);
  });

  test('a cancelled purchase changes nothing', () async {
    final container = await phone.start();
    phone.store.nextBuy = const Cancelled();
    final reply = await container
        .read(storeKeeperProvider)
        .buy(FakeStore.offers.first);
    expect(reply, isA<Cancelled<Entitlements>>());
    expect(await container.read(entitlementRepositoryProvider).load(), isNull);
    expect(
      phone.analytics.sent.map((event) => event.name),
      isNot(contains('subscription_started')),
    );
  });

  test('restores what the Google account has', () async {
    phone.store
      ..bought = phone.plan(PlanKind.yearly, days: 100)
      ..isKnown = false;
    final container = await phone.start();
    container.listen(plusProvider, (_, _) {});
    await container.read(storeKeeperProvider).refresh();
    await settle();
    expect(container.read(plusProvider), isFalse);

    await container.read(storeKeeperProvider).restore();
    await settle();
    expect(container.read(plusProvider), isTrue);
  });

  test('a build without a store refuses, and Plus stays off', () async {
    final container = await phone.start(hasStore: false, wasUsed: true);
    final keeper = container.read(storeKeeperProvider);
    expect(await keeper.loadPlans(), isA<Refused<List<PlanOffer>>>());
    expect(await keeper.restore(), isA<Refused<Entitlements>>());
    expect(container.read(plusProvider), isFalse);
  });

  test('sees renewals of a plan that the store found by itself', () async {
    // After a new installation, looking at the plans is enough to find it.
    var container = await phone.start();
    await container.read(storeKeeperProvider).loadPlans();
    phone.store.announce(phone.plan(PlanKind.monthly, days: 30));
    await settle();
    expect(container.read(storeUsedProvider), isTrue);

    phone.time = monday.add(const Duration(days: 40));
    phone.store.bought = phone.plan(PlanKind.monthly, days: 20);
    container = await phone.start(wasUsed: true)
      ..listen(plusProvider, (_, _) {});
    await settle();
    expect(container.read(plusProvider), isTrue);
  });

  group('signing in to another account', () {
    Future<void> signIn(ProviderContainer container) async {
      phone.backend.addAccount('ann@example.com', {});
      final keeper = container.read(accountKeeperProvider.notifier);
      await keeper.requestCode('ann@example.com');
      await keeper.confirmCode('123456');
      await settle();
    }

    /// A guest who has bought a plan.
    Future<ProviderContainer> startWithPlan() async {
      final container = await phone.start(hasServer: true);
      container.listen(plusProvider, (_, _) {});
      await settle();
      await container.read(storeKeeperProvider).buy(FakeStore.offers.first);
      await settle();
      expect(phone.store.log, contains('open user-1'));
      expect(container.read(plusProvider), isTrue);
      phone.time = monday.add(const Duration(minutes: 5));
      phone.store.log.clear();
      return container;
    }

    test('keeps Plus', () async {
      final container = await startWithPlan();
      await signIn(container);
      expect(phone.store.log.take(2), ['open user-2', 'bring along']);
      expect(container.read(plusProvider), isTrue);

      phone.store.log.clear();
      comeBack();
      await settle();
      expect(phone.store.log, ['open user-2', 'load']);
    });

    test('keeps Plus if the purchases can only move later', () async {
      final container = await startWithPlan();
      phone.store.syncProblem = StoreProblem.offline;
      await signIn(container);
      comeBack();
      await settle();
      expect(container.read(storeUserProvider), 'user-1');
      expect(container.read(plusProvider), isTrue);

      phone.store.syncProblem = null;
      phone.store.log.clear();
      comeBack();
      await settle();
      expect(phone.store.log, ['open user-2', 'bring along', 'load']);
      expect(container.read(storeUserProvider), 'user-2');
      expect(container.read(plusProvider), isTrue);
    });

    test('can buy and restore while the purchases cannot move', () async {
      final container = await startWithPlan();
      phone.store.syncProblem = StoreProblem.failed;
      await signIn(container);
      final keeper = container.read(storeKeeperProvider);
      expect(await keeper.loadPlans(), isA<Answer<List<PlanOffer>>>());
      expect(container.read(storeUserProvider), 'user-1');
      expect(container.read(plusProvider), isTrue);

      expect(
        await keeper.buy(FakeStore.offers.last),
        isA<Answer<Entitlements>>(),
      );
      // The older purchases still have to move.
      expect(container.read(storeUserProvider), 'user-1');

      expect(await keeper.restore(), isA<Answer<Entitlements>>());
      await settle();
      expect(container.read(storeUserProvider), 'user-2');
      expect(container.read(plusProvider), isTrue);

      phone.store.log.clear();
      comeBack();
      await settle();
      expect(phone.store.log, ['open user-2', 'load']);
    });

    test('restoring turns Plus on while the purchases cannot move', () async {
      phone.store
        ..bought = phone.plan(PlanKind.yearly, days: 100)
        ..isKnown = false
        ..syncProblem = StoreProblem.failed;
      final container = await phone.start(
        hasServer: true,
        wasUsed: true,
        lastUser: 'user-0',
      );
      container.listen(plusProvider, (_, _) {});
      await settle();
      expect(container.read(plusProvider), isFalse);

      await container.read(storeKeeperProvider).restore();
      await settle();
      expect(container.read(storeUserProvider), 'user-1');
      expect(container.read(plusProvider), isTrue);
    });

    test('keeps older packs and Plus while they cannot move', () async {
      phone.store.boughtPacks = {'midnight_library'};
      final container = await startWithPlan();
      Future<Entitlements> saved() async =>
          (await container.read(entitlementRepositoryProvider).load())!;
      final keeper = container.read(storeKeeperProvider);
      await keeper.refresh();
      expect((await saved()).packIds, {'midnight_library'});
      phone.store.syncProblem = StoreProblem.failed;
      await signIn(container);

      // The store knows only what the new user buys.
      final reply = await keeper.buyPack(
        const PackOffer(packId: 'phantom_carnival', price: r'$2.99'),
      );
      expect((reply as Answer<Entitlements>).value.packIds, {
        'phantom_carnival',
      });
      expect((await saved()).packIds, {'midnight_library', 'phantom_carnival'});
      expect(container.read(plusProvider), isTrue);

      // It says the same again as news.
      phone.store.announce(phone.store.bought);
      await settle();
      expect((await saved()).packIds, {'midnight_library', 'phantom_carnival'});
      expect(container.read(plusProvider), isTrue);

      // Once everything has moved, only what the store says counts.
      phone.store
        ..syncProblem = null
        ..boughtPacks = {'phantom_carnival'};
      await keeper.refresh();
      expect(container.read(storeUserProvider), 'user-2');
      expect((await saved()).packIds, {'phantom_carnival'});
    });

    test('an old plan of the other account does not end Plus', () async {
      final container = await startWithPlan();
      phone.store.syncProblem = StoreProblem.failed;
      await signIn(container);
      phone.store
        ..isKnown = true
        ..announce(phone.plan(PlanKind.monthly, days: -30));
      await settle();
      expect(container.read(plusProvider), isTrue);
    });

    test('still moves the purchases after a restart', () async {
      phone.store
        ..bought = phone.plan(PlanKind.yearly, days: 100)
        ..isKnown = false;
      // The app was killed between the two steps for user-1.
      final container = await phone.start(
        hasServer: true,
        wasUsed: true,
        lastUser: 'user-0',
      );
      container.listen(plusProvider, (_, _) {});
      await settle();
      comeBack();
      await settle();
      expect(phone.store.log, contains('bring along'));
      expect(container.read(storeUserProvider), 'user-1');
      expect(container.read(plusProvider), isTrue);
    });

    test('ends Plus if the Google account has nothing', () async {
      final container = await startWithPlan();
      phone.store.bought = null;
      await signIn(container);
      expect(container.read(plusProvider), isFalse);
    });
  });

  group('the coin purse', () {
    Future<int> coins() async {
      final container = await phone.start(wasUsed: true);
      await settle();
      final coins =
          (await container.read(walletRepositoryProvider).load()).coins;
      container.dispose();
      return coins;
    }

    test('pays nothing without Plus', () async {
      expect(await coins(), 0);
    });

    test('pays once a week, from Monday on where the user lives', () async {
      phone.store.bought = phone.plan(PlanKind.yearly, days: 365);
      // Still Sunday, 23:59.
      phone.time = DateTime.utc(2027, 1, 3, 18, 29);
      expect(await coins(), 100);
      expect(await coins(), 100);
      phone.time = DateTime.utc(2027, 1, 3, 18, 30);
      expect(await coins(), 200);
      phone.time = DateTime.utc(2027, 1, 8);
      expect(await coins(), 200);
    });

    test('is no trouble if the plan changes while it pays', () async {
      phone.store.bought = phone.plan(PlanKind.yearly, days: 365);
      final container = await phone.start(wasUsed: true);
      await settle();
      phone.time = monday.add(const Duration(days: 7));
      // Each read starts to pay, and the next line takes its `ref` away.
      container
        ..invalidate(coinPurseProvider)
        ..read(coinPurseProvider)
        ..invalidate(coinPurseProvider)
        ..read(coinPurseProvider);
      await settle();
      final wallet = await container.read(walletRepositoryProvider).load();
      expect(wallet.coins, 200);
    });

    test('pays when the user comes back in a new week', () async {
      phone.store.bought = phone.plan(PlanKind.yearly, days: 365);
      final container = await phone.start(wasUsed: true);
      await settle();
      phone.time = monday.add(const Duration(days: 7));
      comeBack();
      await settle();
      final wallet = await container.read(walletRepositoryProvider).load();
      expect(wallet.coins, 200);
    });
  });
}
