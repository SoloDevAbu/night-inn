import 'dart:async';

import 'package:night_inn/data/economy/wallet_repository.dart';
import 'package:night_inn/data/guest/guest_book_repository.dart';
import 'package:night_inn/data/inn/decoration_repository.dart';
import 'package:night_inn/data/inn/inn_repository.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/domain/balance/friend_balance.dart';
import 'package:night_inn/domain/core/utc.dart';
import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/friends/friend_rules.dart';
import 'package:night_inn/domain/friends/gift.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/local_time_zone.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/friends/friends_server.dart';
import 'package:night_inn/features/guests/guests.dart';

/// What was in a gift.
sealed class GiftContent extends Value {
  const new();
}

final class PresentInside extends GiftContent {
  const new(this.item);

  final DecorationItem item;

  @override
  List<Object?> get props => [item];
}

final class GuestInside extends GiftContent {
  const new(this.profile);

  final GuestProfile profile;

  @override
  List<Object?> get props => [profile];
}

final class PrankInside extends GiftContent {
  const new(this.monster);

  final MonsterKind monster;

  @override
  List<Object?> get props => [monster];
}

final class RepairInside extends GiftContent {
  const new(this.area);

  final AreaId area;

  @override
  List<Object?> get props => [area];
}

/// Something that this inn has no room for. Only the coins stay.
final class OnlyCoinsInside extends GiftContent {
  const new();

  @override
  List<Object?> get props => const [];
}

enum SendResult {
  sent,

  /// The friend got one today, or has not opened the last one.
  alreadySent,
  notEnoughCoins,

  /// They are no friends any more, or the server does not know this kind yet.
  refused,
  signedOut,
  noConnection,
}

/// Sends gifts, and puts what arrives into the inn on this phone.
final class GiftExchange {
  const new({
    required this._server,
    required this._wallet,
    required this._inns,
    required this._decorations,
    required this._book,
    required this._clock,
    required this._zone,
    required this._newId,
  });

  final FriendsServer _server;
  final WalletRepository _wallet;
  final InnRepository _inns;
  final DecorationRepository _decorations;
  final GuestBookRepository _book;
  final UtcClock _clock;
  final LocalTimeZone _zone;
  final String Function() _newId;

  static String _paymentOf(Gift gift) => 'gift-${gift.id}';

  /// What waits to be opened, oldest first.
  Future<Reply<List<Gift>>> load() async {
    final reply = await _server.loadGifts();
    if (reply is! Done<List<Gift>>) return reply;
    final known = await _wallet.loadKnown(reply.value.map(_paymentOf));
    final opened = [
      for (final gift in reply.value)
        if (known.contains(_paymentOf(gift))) gift.id,
    ];
    // The server missed that they were opened. If it misses this too, the next
    // time will do.
    if (opened.isNotEmpty) unawaited(_server.markOpened(opened));
    return Done([
      for (final gift in reply.value)
        if (!opened.contains(gift.id)) gift,
    ]);
  }

  /// Puts what is in [gift] into the inn. However often it is called, and
  /// whenever the app is killed, a gift counts once.
  Future<GiftContent> open(
    Gift gift, {
    required DecorationCatalog decorations,
    required GuestCatalog guests,
  }) async {
    final inn = await _inns.load() ?? (throw StateError('There is no inn yet'));
    final content = _look(gift, inn, decorations, guests);
    final now = _clock();
    await _wallet.pay(
      CoinEntry(
        id: _paymentOf(gift),
        amount: FriendBalance.coins(gift.kind),
        reason: CoinReason.gift,
        at: now,
      ),
      deliver: () async {
        switch (content) {
          case PresentInside(:final item):
            await _decorations.save(
              OwnedDecoration(id: _paymentOf(gift), decorationId: item.id),
            );
          case GuestInside(:final profile):
            final today = _zone.dateAt(now);
            await _book.change(
              (book) => book.welcome(profile.guest.id, _arrival(book, today)),
            );
          case RepairInside(:final area):
            await _inns.change(
              (inn) => inn.mend(area, FriendBalance.repairPoints),
            );
          case PrankInside() || OnlyCoinsInside():
        }
      },
    );
    // Nobody should wait for this. If it gets lost, [load] says it again.
    unawaited(_server.markOpened([gift.id]));
    return content;
  }

  /// The inn shows whoever came on the latest date, and a night counts for the
  /// evening it began. So a guest from a friend joins the guests of last night
  /// instead of taking their place.
  static LocalDate _arrival(GuestBook book, LocalDate today) {
    // After midnight, last night began two dates ago.
    final lastNight = today.addDays(-2);
    LocalDate? latest;
    for (final GuestEntry(lastVisit: date) in book.entries.values) {
      if (date >= lastNight && (latest == null || date > latest)) latest = date;
    }
    return latest ?? today;
  }

  static GiftContent _look(
    Gift gift,
    Inn inn,
    DecorationCatalog decorations,
    GuestCatalog guests,
  ) {
    final openAreas = inn.areas.keys.toSet();
    final id = gift.contentId;
    return switch (gift.kind) {
      GiftKind.present => switch (decorations[id]) {
        final item?
            when FriendRules.canGive(item.decoration, openAreas: openAreas) =>
          PresentInside(item),
        _ => const OnlyCoinsInside(),
      },
      GiftKind.guest => switch (guests[id]) {
        final profile?
            when FriendRules.canVisit(profile.guest, openAreas: openAreas) =>
          GuestInside(profile),
        _ => const OnlyCoinsInside(),
      },
      GiftKind.prank => switch (FriendRules.prankster(id)) {
        final monster? => PrankInside(monster),
        null => const OnlyCoinsInside(),
      },
      GiftKind.repair => switch (AreaId.values.asNameMap()[id]) {
        final area? when openAreas.contains(area) => RepairInside(area),
        _ => const OnlyCoinsInside(),
      },
    };
  }

  /// Sends one gift. A present costs [price] coins, the rest is free.
  Future<SendResult> send(
    String friendId,
    GiftKind kind,
    String contentId, {
    int price = 0,
  }) async {
    if ((await _wallet.load()).coins < price) return SendResult.notEnoughCoins;
    final id = _newId();
    final reply = await _server.send(
      id: id,
      friendId: friendId,
      kind: kind,
      contentId: contentId,
    );
    switch (reply) {
      case Failed(code: FriendsServer.alreadySent):
        return SendResult.alreadySent;
      case Failed(problem: BackendProblem.signedOut):
        return SendResult.signedOut;
      // It may have arrived all the same. Then the present is on the house,
      // because nobody should pay for something that may be lost.
      case Failed(
        problem: BackendProblem.unreachable || BackendProblem.tooMany,
      ):
        return SendResult.noConnection;
      case Failed():
        return SendResult.refused;
      case Done():
        if (price > 0) {
          await _wallet.pay(
            CoinEntry(
              id: 'gift-sent-$id',
              amount: -price,
              reason: CoinReason.gift,
              at: _clock(),
            ),
          );
        }
        return SendResult.sent;
    }
  }
}
