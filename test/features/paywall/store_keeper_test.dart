import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/remote/account_keeper.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/domain/entitlement/entitlements.dart';
import 'package:night_inn/features/paywall/fake_store.dart';
import 'package:night_inn/features/paywall/paywall.dart';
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

  test('tells the store who the user is, and when that changes', () async {
    final container = await phone.start(hasServer: true, wasUsed: true);
    await settle();
    final keeper = container.read(accountKeeperProvider.notifier);
    await keeper.idle;
    await settle();
    expect(phone.store.log, contains('open user-1'));

    phone.backend.addAccount('ann@example.com', {});
    phone.store.log.clear();
    await keeper.requestCode('ann@example.com');
    await keeper.confirmCode('123456');
    await settle();
    expect(phone.store.log, contains('open user-2'));
    expect(phone.store.log, isNot(contains('open null')));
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
