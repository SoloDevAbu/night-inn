import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/domain/friends/gift.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/friends/fake_friends_server.dart';
import 'package:night_inn/features/friends/friends_providers.dart';
import 'package:night_inn/features/friends/gift_exchange.dart';

import '../guests/support.dart';
import 'support.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeFriendsServer server;
  setUp(() => server = serverWithMina());

  Future<GiftContent> open(ProviderContainer container, Gift gift) async {
    final decorations = await container.read(decorationCatalogProvider.future);
    return await container
        .read(giftExchangeProvider)!
        .open(gift, decorations: decorations, guests: testCatalog);
  }

  Future<List<Gift>> load(ProviderContainer container) async =>
      ((await container.read(giftExchangeProvider)!.load()) as Done<List<Gift>>)
          .value;

  group('opening', () {
    test('a present goes to storage, once', () async {
      final container = await friendsContainer(server);
      final present = gift(GiftKind.present, 'round_rug');
      server.gifts.add(present);

      for (var i = 0; i < 2; i++) {
        final content = await open(container, present);
        expect((content as PresentInside).item.id, 'round_rug');
      }
      final piece = (await container.decorations()).single;
      expect(piece.decorationId, 'round_rug');
      expect(piece.placement, isNull);
      expect(await container.coins(), 1);
      expect(server.gifts, isEmpty);
    });

    test('a guest signs the guest book, once', () async {
      final container = await friendsContainer(server);
      final guest = gift(GiftKind.guest, 'crumb');
      server.gifts.add(guest);
      final inn = await container.inn();
      expect(inn.isOpen(AreaId.kitchen), isFalse);
      expect(await open(container, guest), const OnlyCoinsInside());
      expect((await container.book()).entries, isEmpty);

      final pip = gift(GiftKind.guest, 'barnaby_sheet', id: 'g2');
      for (var i = 0; i < 2; i++) {
        expect(await open(container, pip), isA<GuestInside>());
      }
      final entry = (await container.book()).entries['barnaby_sheet']!;
      expect(entry.visits, 1);
      expect(entry.lastVisit, LocalDate(2026, 12, 28));
      expect(await container.coins(), 10);
    });

    test('a guest joins those of last night in the house', () async {
      // It is the 28th, and a night counts for the evening it began.
      for (final (last, date) in [
        (LocalDate(2026, 12, 27), LocalDate(2026, 12, 27)),
        (LocalDate(2026, 12, 26), LocalDate(2026, 12, 26)),
        (LocalDate(2026, 12, 20), LocalDate(2026, 12, 28)),
      ]) {
        final container = await friendsContainer(server);
        await container
            .read(guestBookRepositoryProvider)
            .change((book) => book.welcome('barnaby_sheet', last));
        await open(container, gift(GiftKind.guest, 'mothilda'));
        final book = await container.book();
        expect(book.entries['mothilda']!.lastVisit, date);
        expect(book.entries['barnaby_sheet']!.lastVisit, last);
      }
    });

    test('nobody waits until the server knows', () async {
      final slow = _SlowServer()..gifts.add(gift(GiftKind.prank, 'ping_imp'));
      final container = await friendsContainer(slow);
      expect(await open(container, slow.gifts.single), isA<PrankInside>());
      expect(await container.coins(), 2);
      expect(await load(container), isEmpty);
    });

    test('a prank breaks nothing, whatever the monster', () async {
      final container = await friendsContainer(server, coins: 10);
      final before = await container.inn();
      for (final id in [
        'scroll_goblin',
        'ping_imp',
        'glare_moth',
        'doom_wisp',
        'tab_hydra',
      ]) {
        expect(
          await open(container, gift(GiftKind.prank, id, id: id)),
          isA<PrankInside>(),
        );
      }
      expect(await container.inn(), before);
      expect(await container.coins(), 20);
      expect(
        await open(container, gift(GiftKind.prank, 'ping_imp', id: 'x')),
        const PrankInside(MonsterKind.pingImp),
      );
    });

    test('a friend mends a part of the damage, once', () async {
      final container = await friendsContainer(
        server,
        inn: Inn(
          id: 'inn',
          name: 'Inn',
          seed: 1,
          areas: [Area(AreaId.lobby, damage: 25), Area(AreaId.bedrooms)],
        ),
      );
      final help = gift(GiftKind.repair, 'lobby');
      await open(container, help);
      await open(container, help);
      expect((await container.inn()).areas[AreaId.lobby]!.damage, 15);
      await open(container, gift(GiftKind.repair, 'bedrooms', id: 'g2'));
      expect((await container.inn()).areas[AreaId.bedrooms]!.damage, 0);
    });

    test('what does not fit only leaves coins', () async {
      final container = await friendsContainer(server);
      for (final (index, (kind, id)) in [
        (GiftKind.present, 'golden_throne'),
        (GiftKind.present, 'garden_gnome'),
        (GiftKind.guest, 'nobody'),
        (GiftKind.guest, 'duchess_ottoline'),
        (GiftKind.prank, 'dragon'),
        (GiftKind.repair, 'tower'),
        (GiftKind.repair, 'attic'),
      ].indexed) {
        expect(
          await open(container, gift(kind, id, id: '$index')),
          const OnlyCoinsInside(),
          reason: id,
        );
      }
      expect(await container.decorations(), isEmpty);
      expect((await container.book()).entries, isEmpty);
      expect((await container.inn()).areas, hasLength(2));
    });

    test(
      'works if the server does not hear of it, and tells it later',
      () async {
        final container = await friendsContainer(server);
        final prank = gift(GiftKind.prank, 'ping_imp');
        final other = gift(GiftKind.prank, 'doom_wisp', id: 'g2');
        server.gifts.addAll([prank, other]);
        server.problem = BackendProblem.unreachable;
        await open(container, prank);
        expect(await container.coins(), 2);
        expect(server.gifts, hasLength(2));

        server.problem = null;
        expect(await load(container), [other]);
        expect(server.gifts, [other]);
      },
    );
  });

  group('sending', () {
    Future<SendResult> send(
      ProviderContainer container, {
      GiftKind kind = GiftKind.present,
      int price = 30,
    }) => container
        .read(giftExchangeProvider)!
        .send('mina', kind, 'round_rug', price: price);

    test('a present is paid once it is on its way', () async {
      final container = await friendsContainer(server, coins: 50);
      expect(await send(container), SendResult.sent);
      expect(server.sent, [('mina', GiftKind.present, 'round_rug')]);
      expect(await container.coins(), 20);

      expect(await send(container, price: 5), SendResult.alreadySent);
      expect(await container.coins(), 20);
    });

    test('without enough coins nothing is sent', () async {
      final container = await friendsContainer(server, coins: 29);
      expect(await send(container), SendResult.notEnoughCoins);
      expect(server.sent, isEmpty);
      expect(await container.coins(), 29);
    });

    test('the rest is free', () async {
      final container = await friendsContainer(server);
      expect(
        await send(container, kind: GiftKind.guest, price: 0),
        SendResult.sent,
      );
      expect(
        await container.read(walletRepositoryProvider).loadHistory(),
        isEmpty,
      );
    });

    test('what fails costs nothing', () async {
      final container = await friendsContainer(server, coins: 50);
      for (final (problem, result) in [
        (BackendProblem.unreachable, SendResult.noConnection),
        (BackendProblem.tooMany, SendResult.noConnection),
        (BackendProblem.signedOut, SendResult.signedOut),
        (BackendProblem.refused, SendResult.refused),
      ]) {
        server.problem = problem;
        expect(await send(container), result);
      }
      expect(await container.coins(), 50);
    });
  });
}

/// Never answers when it hears that a gift was opened.
class _SlowServer extends FakeFriendsServer {
  @override
  Future<Reply<void>> markOpened(Iterable<String> giftIds) =>
      Completer<Reply<void>>().future;
}
