import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/remote/account_keeper.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
import 'package:night_inn/domain/entitlement/entitlements.dart';
import 'package:night_inn/features/paywall/plus_providers.dart';
import 'package:night_inn/features/paywall/plus_store.dart';

/// How a request treats purchases that still have to move to the user.
enum _Move {
  /// Its answer would be wrong before they have moved.
  first,

  /// It works without them. Google can refuse to move them every time, and the
  /// user must still be able to buy.
  ifPossible,

  /// It moves them itself.
  byRequest,
}

/// Talks to the store and saves what it says, so that the app knows what the
/// user owns without a connection.
final class StoreKeeper {
  new _(this._ref);

  factory start(Ref ref) {
    final keeper = StoreKeeper._(ref);
    final lifecycle = AppLifecycleListener(onResume: keeper._refreshIfUsed);
    final changes = ref
        .watch(plusStoreProvider)
        ?.changes
        .listen(keeper._onNews);
    ref
      ..onDispose(lifecycle.dispose)
      ..onDispose(() => changes?.cancel())
      ..listen(accountKeeperProvider, (last, next) {
        final id = _userId(next);
        if (id != null && last != null && id != _userId(last)) {
          keeper._refreshIfUsed();
        }
      });
    keeper._refreshIfUsed();
    return keeper;
  }

  final Ref _ref;
  Future<void> _lastJob = Future.value();

  static String? _userId(AccountState state) => switch (state) {
    NoServer() => null,
    Guest(:final account) => account?.id,
    LookingForInn(:final account) ||
    ChoosingInn(:final account) ||
    SignedIn(:final account) => account.id,
  };

  /// Whether purchases still have to move to the user called [id]. Stays true,
  /// also after a restart, until the store has done it.
  bool _owesPurchases(String? id) =>
      id != null &&
      _ref.read(storeUsedProvider) &&
      _ref.read(storeUserProvider) != id;

  /// Whether [news] shows nothing only because the purchases are still with
  /// another user.
  bool _isTooEarly(Entitlements news) =>
      !news.isPremiumAt(news.checkedAt) &&
      news.packIds.isEmpty &&
      _owesPurchases(_userId(_ref.read(accountKeeperProvider)));

  void _onNews(Entitlements news) {
    if (!_isTooEarly(news)) unawaited(_inTurn(() => _save(news)));
  }

  void _refreshIfUsed() {
    if (_ref.read(storeUsedProvider)) unawaited(refresh());
  }

  /// Asks the store what the user owns. Without a connection, everything stays
  /// as it is.
  Future<void> refresh() =>
      _inTurn(() => _askAndSave((store) => store.load(), move: _Move.first));

  Future<StoreReply<List<PlanOffer>>> loadPlans() =>
      _inTurn(() => _ask((store) => store.loadPlans(), move: _Move.ifPossible));

  Future<StoreReply<Entitlements>> buy(PlanOffer plan) => _inTurn(() async {
    await _ref.read(storeUsedProvider.notifier).set(true);
    final reply = await _askAndSave(
      (store) => store.buy(plan),
      move: _Move.ifPossible,
    );
    if (reply case Answer(value: Entitlements(:final subscription?))) {
      _ref
          .read(telemetryProvider)
          .track(AnalyticsEvent.subscriptionStarted(subscription.kind));
    }
    return reply;
  });

  Future<StoreReply<List<PackOffer>>> loadPacks(List<String> packIds) =>
      _inTurn(
        () => _ask((store) => store.loadPacks(packIds), move: _Move.ifPossible),
      );

  Future<StoreReply<Entitlements>> buyPack(PackOffer pack) => _inTurn(() async {
    await _ref.read(storeUsedProvider.notifier).set(true);
    return await _askAndSave(
      (store) => store.buyPack(pack),
      move: _Move.ifPossible,
    );
  });

  Future<StoreReply<Entitlements>> restore() => _inTurn(() async {
    await _ref.read(storeUsedProvider.notifier).set(true);
    return await _askAndSave((store) => store.restore(), move: _Move.byRequest);
  });

  Future<StoreReply<Entitlements>> _askAndSave(
    Future<StoreReply<Entitlements>> Function(PlusStore store) request, {
    required _Move move,
  }) async {
    final reply = await _ask(request, move: move);
    if (reply case Answer(:final value) when !_isTooEarly(value)) {
      await _save(value);
    }
    return reply;
  }

  Future<StoreReply<T>> _ask<T>(
    Future<StoreReply<T>> Function(PlusStore store) request, {
    required _Move move,
  }) async {
    final store = _ref.read(plusStoreProvider);
    if (store == null) return const Refused(StoreProblem.failed);
    final userId = _userId(_ref.read(accountKeeperProvider));
    // Does little if the store is already open for this user.
    final opened = await store.open(userId);
    if (opened is! Answer) return Refused(_problemOf(opened));
    if (move != _Move.byRequest && _owesPurchases(userId)) {
      final moved = await store.bringAlong();
      if (moved is Answer) {
        await _ref.read(storeUserProvider.notifier).set(userId!);
      } else if (move == _Move.first) {
        return Refused(_problemOf(moved));
      }
    }
    final reply = await request(store);
    if (move == _Move.byRequest && reply is Answer && userId != null) {
      await _ref.read(storeUserProvider.notifier).set(userId);
    }
    return reply;
  }

  static StoreProblem _problemOf(StoreReply<void> reply) =>
      reply is Refused<void> ? reply.problem : StoreProblem.failed;

  Future<void> _save(Entitlements news) async {
    final repository = _ref.read(entitlementRepositoryProvider);
    final saved = await repository.load();
    // Without a connection the store repeats an answer from before.
    if (saved != null && news.checkedAt.isBefore(saved.checkedAt)) return;
    final isWaiting = _owesPurchases(_userId(_ref.read(accountKeeperProvider)));
    await repository.save(
      isWaiting && saved != null ? _together(saved, news) : news,
    );
    // The store finds what was bought before a new installation by itself, and
    // only somebody who asks again sees that it was renewed.
    if (news.subscription != null || news.packIds.isNotEmpty) {
      await _ref.read(storeUsedProvider.notifier).set(true);
    }
  }

  /// While purchases still have to move, [news] shows only what the user has
  /// bought since. What the phone knew before is still theirs.
  static Entitlements _together(Entitlements saved, Entitlements news) =>
      Entitlements(
        checkedAt: news.checkedAt,
        subscription: news.isPremiumAt(news.checkedAt)
            ? news.subscription
            : saved.subscription ?? news.subscription,
        packIds: {...saved.packIds, ...news.packIds},
      );

  /// Runs one job after the other, so that an old answer cannot replace a new
  /// one.
  Future<T> _inTurn<T>(Future<T> Function() job) {
    final result = _lastJob.then((_) => job());
    // Whoever waits for the result gets the error. The next job still runs.
    _lastJob = result.then((_) {}, onError: (_, _) {});
    return result;
  }
}
