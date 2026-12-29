import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/domain/balance/shared_inn_balance.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/features/friends/friends.dart';
import 'package:night_inn/features/shared_inn/fake_shared_inn_server.dart';
import 'package:night_inn/features/shared_inn/shared_guests.dart';
import 'package:night_inn/features/shared_inn/shared_inn_providers.dart';
import 'package:night_inn/features/shared_inn/shared_nights.dart';
import 'package:night_inn/features/shared_inn/shared_payments.dart';

import '../challenges/support.dart' show ChallengesContainer, friday;
import '../friends/support.dart';
import 'support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeSharedInnServer server;
  late ProviderContainer container;
  setUp(() async {
    server = FakeSharedInnServer()..inn = sharedInn(partner: mina);
    container = await friendsContainer(
      serverWithMina(),
      coins: 200,
      now: () => friday,
      overrides: [sharedInnWith(server)],
    );
  });

  group('the effect of a night', () {
    final inn = sharedInn().inn;

    test('good ones pay and mend, bad ones break', () {
      expect(SharedInnBalance.night(NightGrade.good, inn).earned, 16);
      for (final grade in NightGrade.values) {
        final (:earned, :mended, :broken) = SharedInnBalance.night(grade, inn);
        expect(earned, greaterThan(0));
        expect(mended > 0, grade.isGood);
        expect(broken > 0, !grade.isGood);
      }
    });

    test('stays within what the server takes', () {
      final finest = Inn(
        id: 'inn',
        name: 'Inn',
        seed: 1,
        areas: [
          for (final area in AreaId.values) Area(area, level: Area.maxLevel),
        ],
      );
      for (final grade in NightGrade.values) {
        final effect = SharedInnBalance.night(grade, finest);
        expect(effect.earned, lessThanOrEqualTo(100));
        expect(effect.mended, lessThanOrEqualTo(40));
        expect(effect.broken, lessThanOrEqualTo(40));
      }
    });
  });

  group('payments', () {
    late SharedPayments payments;
    setUp(() => payments = container.read(sharedPaymentsProvider)!);
    Object? waiting() =>
        container.read(settingsStoreProvider).read(SharedPayments.settingKey);

    test('move coins from the wallet to the purse', () async {
      expect(await payments.give('me', 100), GiveResult.given);
      expect(await container.coins(), 100);
      expect(server.inn!.coins, 400);
      expect(waiting(), isEmpty);
    });

    test('take nothing without enough coins', () async {
      expect(await payments.give('me', 250), GiveResult.notEnoughCoins);
      expect(await container.coins(), 200);
      expect(server.inn!.coins, 300);
      expect(waiting(), isEmpty);
    });

    test('arrive once when the answer gets lost', () async {
      server.losesAnswer = true;
      expect(await payments.give('me', 100), GiveResult.onTheWay);
      expect(await payments.deliver('me'), isTrue);
      expect(await payments.deliver('me'), isFalse);
      expect(await container.coins(), 100);
      expect(server.inn!.coins, 400);
    });

    test('wait for a connection, and for their own user', () async {
      server.problem = BackendProblem.unreachable;
      expect(await payments.give('me', 25), GiveResult.onTheWay);
      expect(await payments.give('me', 100), GiveResult.onTheWay);
      expect(await payments.deliver('me'), isFalse);
      server.problem = null;
      expect(await payments.deliver('someone else'), isFalse);
      expect(server.inn!.coins, 300);
      expect(await payments.deliver('me'), isTrue);
      expect(server.inn!.coins, 425);
      expect(await container.coins(), 75);
    });

    test('come back when there is no inn', () async {
      server.inn = null;
      expect(await payments.give('me', 100), GiveResult.noInn);
      expect(await container.coins(), 200);
      expect(waiting(), isEmpty);
    });

    test('send nothing if the app ended before the coins were taken', () async {
      await container.read(settingsStoreProvider).write(
        SharedPayments.settingKey,
        ['me|lost|100'],
      );
      expect(await payments.deliver('me'), isFalse);
      expect(server.inn!.coins, 300);
      expect(waiting(), isEmpty);
    });

    test('still arrive after the user has brought an inn back', () async {
      server.problem = BackendProblem.unreachable;
      expect(await payments.give('me', 100), GiveResult.onTheWay);
      // As SavedGameRepository.replaceWith() does.
      final db = container.read(databaseProvider);
      await db.delete(db.coinEntries).go();
      server.problem = null;
      expect(await payments.deliver('me'), isTrue);
      expect(server.inn!.coins, 400);
      expect(waiting(), isEmpty);
    });

    test('arrive if the app ended right after the wallet paid', () async {
      server.problem = BackendProblem.unreachable;
      await payments.give('me', 100);
      final settings = container.read(settingsStoreProvider);
      final [note] = settings.read(SharedPayments.settingKey)! as List<String>;
      await settings.write(SharedPayments.settingKey, [
        note.substring(0, note.lastIndexOf('|')),
      ]);
      server.problem = null;
      expect(await payments.deliver('me'), isTrue);
      expect(server.inn!.coins, 400);
    });

    test('are not sent again after they came back', () async {
      server.inn = null;
      await payments.give('me', 100);
      final id = server.payments;
      expect(id, isEmpty);
      // The app ended before it could forget the payment.
      final history = await container
          .read(walletRepositoryProvider)
          .loadHistory();
      final back = history.firstWhere((entry) => entry.id.endsWith('-back'));
      final payment = back.id.substring('shared-'.length, back.id.length - 5);
      await container.read(settingsStoreProvider).write(
        SharedPayments.settingKey,
        ['me|$payment|100|paid'],
      );
      server.inn = sharedInn();
      expect(await payments.deliver('me'), isFalse);
      expect(server.inn!.coins, 300);
      expect(await container.coins(), 200);
    });
  });

  group('the keeper', () {
    test('asks nothing for someone without a shared inn', () async {
      await container.read(innFreeUserProvider.notifier).set('me');
      container.read(sharedInnKeeperProvider);
      await container.sleep([28]);
      await pumpEventQueue();
      expect(server.nights, isEmpty);
    });

    test('tells the inn about every night, once', () async {
      await container.sleep([28, 29]);
      container.listen(sharedInnKeeperProvider, (_, _) {});
      await _until(() => server.nights.length == 2);
      expect(server.nights.keys, [
        LocalDate(2026, 12, 28),
        LocalDate(2026, 12, 29),
      ]);
      // The next night, without anybody opening a screen.
      await container.sleep([30]);
      await _until(() => server.nights.length == 3);
      await _until(() => container.shownInn?.coins == server.inn!.coins);

      server.nights.clear();
      container.read(friendsRefreshProvider.notifier).now();
      await container.read(sharedHouseProvider.future);
      await pumpEventQueue();
      expect(server.nights, isEmpty);
    });

    test('tells it later when there is no connection', () async {
      container.listen(sharedInnKeeperProvider, (_, _) {});
      await container.openHouse();
      server.problem = BackendProblem.unreachable;
      await container.sleep([28]);
      await pumpEventQueue();
      expect(server.nights, isEmpty);
      server.problem = null;
      container.read(friendsRefreshProvider.notifier).now();
      await _until(() => server.nights.length == 1);
    });

    test('delivers coins that were on the way', () async {
      server.problem = BackendProblem.unreachable;
      await container.read(sharedPaymentsProvider)!.give('me', 100);
      server.problem = null;
      container.listen(sharedInnKeeperProvider, (_, _) {});
      await _until(() => container.shownInn?.coins == 400);
    });

    test('brings coins back that found no inn', () async {
      server.problem = BackendProblem.unreachable;
      final before = await container.coins();
      await container.read(sharedPaymentsProvider)!.give('me', 100);
      expect(await container.coins(), before - 100);
      server
        ..problem = null
        ..inn = null;
      await container.read(innFreeUserProvider.notifier).set('me');
      container.listen(sharedInnKeeperProvider, (_, _) {});
      await _until(
        () => !container.read(sharedPaymentsProvider)!.isWaiting('me'),
      );
      expect(await container.coins(), before);
    });
  });

  test('keeps what other users of this phone have told', () async {
    final settings = container.read(settingsStoreProvider);
    await settings.write(SharedNights.settingKey, ['ben|2026-12-28']);
    await container.sleep([28]);
    container.listen(sharedInnKeeperProvider, (_, _) {});
    await _until(() => server.nights.isNotEmpty);
    await pumpEventQueue();
    expect(settings.read(SharedNights.settingKey), [
      'ben|2026-12-28',
      'me|2026-12-28',
    ]);
  });

  test('guests of both partners take turns', () {
    final inn = sharedInn().inn;
    expect(sharedGuests(inn: inn, own: ['a', 'b', 'c'], partners: ['b', 'd']), [
      'a',
      'b',
      'd',
      'c',
    ]);
    expect(
      sharedGuests(
        inn: inn,
        own: [for (var i = 0; i < 9; i++) 'own$i'],
        partners: [for (var i = 0; i < 9; i++) 'p$i'],
      ),
      ['own0', 'p0', 'own1', 'p1', 'own2', 'p2'],
    );
  });
}

Future<void> _until(bool Function() holds) async {
  for (var i = 0; i < 100 && !holds(); i++) {
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  expect(holds(), isTrue);
}
