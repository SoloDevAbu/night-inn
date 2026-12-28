import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/economy/wallet_repository.dart';
import 'package:night_inn/data/entitlement/entitlement_repository.dart';
import 'package:night_inn/data/inn/decoration_repository.dart';
import 'package:night_inn/data/inn/inn_repository.dart';
import 'package:night_inn/data/quest/quest_repository.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/entitlement/entitlements.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/quest/quest.dart';
import 'package:night_inn/domain/time/local_date.dart';

import '../domain/support.dart';
import 'support.dart';

final _at = DateTime.utc(2026, 6, 1, 8);

void main() {
  late AppDatabase db;
  setUp(() => db = memoryDatabase());

  CoinEntry coins(String id, int amount) =>
      CoinEntry(id: id, amount: amount, reason: CoinReason.gift, at: _at);

  group('InnRepository', () {
    late InnRepository inns;
    setUp(() => inns = InnRepository(db));

    test('never replaces an inn that is already there', () async {
      expect(await inns.load(), isNull);
      await inns.create(newInn());
      final grown = await inns.change(
        (inn) => inn.unlock(AreaId.tower).levelUp(AreaId.tower).rename('Nap'),
      );
      expect(await inns.create(newInn(seed: 99)), grown);
      expect(await inns.load(), grown);
    });

    test('refuses a change that swaps the inn', () async {
      await inns.create(newInn());
      await expectLater(
        inns.change((_) => newInn(seed: 99)),
        throwsArgumentError,
      );
      expect(await inns.load(), newInn());
    });
  });

  group('WalletRepository', () {
    late WalletRepository wallet;
    setUp(() => wallet = WalletRepository(db));

    test('saves each payment once', () async {
      expect(await wallet.load(), Wallet());
      expect(await wallet.pay(coins('a', 10)), PaymentResult.saved);
      expect(await wallet.pay(coins('a', 10)), PaymentResult.alreadySaved);
      expect(await wallet.load(), Wallet(10));
    });

    test('never goes below zero, even with two purchases at once', () async {
      await wallet.pay(coins('start', 10));
      final results = await Future.wait([
        wallet.pay(coins('a', -10)),
        wallet.pay(coins('b', -1)),
      ]);
      expect(results, [PaymentResult.saved, PaymentResult.notEnoughCoins]);
      expect(await wallet.load(), Wallet());
    });

    test('delivers only what was paid for', () async {
      final decorations = DecorationRepository(db);
      const lamp = OwnedDecoration(id: '1', decorationId: 'lamp');
      Future<PaymentResult> buy() =>
          wallet.pay(coins('buy', -5), deliver: () => decorations.save(lamp));

      expect(await buy(), PaymentResult.notEnoughCoins);
      expect(await decorations.load(), isEmpty);
      await wallet.pay(coins('start', 5));
      expect(await buy(), PaymentResult.saved);
      expect(await decorations.load(), [lamp]);
    });

    test('takes nothing when the delivery fails', () async {
      await wallet.pay(coins('start', 5));
      await expectLater(
        wallet.pay(
          coins('buy', -5),
          deliver: () async => throw StateError('no room'),
        ),
        throwsStateError,
      );
      expect(await wallet.load(), Wallet(5));
    });

    test('shows the newest history first', () async {
      final late = CoinEntry(
        id: 'late',
        amount: 1,
        reason: CoinReason.night,
        at: _at.add(const Duration(days: 1)),
      );
      await wallet.pay(late);
      await wallet.pay(coins('a', 2));
      await wallet.pay(coins('b', 3));
      expect(await wallet.loadHistory(limit: 2), [late, coins('b', 3)]);
    });
  });

  test('decorations move between rooms and storage', () async {
    final decorations = DecorationRepository(db);
    const stored = OwnedDecoration(id: '1', decorationId: 'lamp');
    final placed = stored.placeAt(
      const Placement(area: AreaId.lobby, x: 3, y: -1),
    );
    await decorations.save(placed);
    expect(await decorations.load(), [placed]);
    await decorations.save(placed.store());
    expect(await decorations.load(), [stored]);
  });

  group('QuestRepository', () {
    late QuestRepository quests;
    final date = LocalDate(2026, 6, 1);
    final quest = DailyQuest(
      id: 'q',
      date: date,
      kind: QuestKind.repairDamage,
      target: 3,
      reward: 7,
    );
    setUp(() async {
      quests = QuestRepository(db);
      await quests.addAll([quest]);
    });

    test('adding a day again keeps the progress', () async {
      await quests.advance('q', 2);
      await quests.addAll([quest]);
      expect(await quests.loadDay(date), [quest.advance(2)]);
      expect(await quests.loadDay(date.addDays(1)), isEmpty);
    });

    test('pays the reward once, and only when complete', () async {
      expect(await quests.claim('q', _at), isNull);
      await quests.advance('q', 5);
      final claims = await Future.wait([
        quests.claim('q', _at),
        quests.claim('q', _at),
      ]);
      expect(claims, [quest.advance(3).claim(_at), null]);
      expect(await quests.loadDay(date), [claims.first]);
      expect(await WalletRepository(db).load(), Wallet(7));
    });
  });

  test('entitlements are replaced by the latest answer', () async {
    final repository = EntitlementRepository(db);
    expect(await repository.load(), isNull);
    final first = Entitlements(
      checkedAt: _at,
      subscription: Subscription(
        kind: PlanKind.yearly,
        expiresAt: _at.add(const Duration(days: 9)),
      ),
      packIds: const {'attic', 'moon'},
    );
    await repository.save(first);
    expect(await repository.load(), first);

    final second = Entitlements(checkedAt: _at, packIds: const {'moon'});
    await repository.save(second);
    expect(await repository.load(), second);
  });
}
