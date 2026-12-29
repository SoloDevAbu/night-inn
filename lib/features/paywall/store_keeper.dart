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
        .listen((news) => keeper._inTurn(() => keeper._save(news)));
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

  void _refreshIfUsed() {
    if (_ref.read(storeUsedProvider)) unawaited(refresh());
  }

  /// Asks the store what the user owns. Without a connection, everything stays
  /// as it is.
  Future<void> refresh() => _inTurn(() => _askAndSave((store) => store.load()));

  Future<StoreReply<List<PlanOffer>>> loadPlans() =>
      _inTurn(() => _ask((store) => store.loadPlans()));

  Future<StoreReply<Entitlements>> buy(PlanOffer plan) => _inTurn(() async {
    await _ref.read(storeUsedProvider.notifier).set(true);
    final reply = await _askAndSave((store) => store.buy(plan));
    if (reply case Answer(value: Entitlements(:final subscription?))) {
      _ref
          .read(telemetryProvider)
          .track(AnalyticsEvent.subscriptionStarted(subscription.kind));
    }
    return reply;
  });

  Future<StoreReply<Entitlements>> restore() => _inTurn(() async {
    await _ref.read(storeUsedProvider.notifier).set(true);
    return await _askAndSave((store) => store.restore());
  });

  Future<StoreReply<Entitlements>> _askAndSave(
    Future<StoreReply<Entitlements>> Function(PlusStore store) request,
  ) async {
    final reply = await _ask(request);
    if (reply case Answer(:final value)) await _save(value);
    return reply;
  }

  Future<StoreReply<T>> _ask<T>(
    Future<StoreReply<T>> Function(PlusStore store) request,
  ) async {
    final store = _ref.read(plusStoreProvider);
    if (store == null) return const Refused(StoreProblem.failed);
    // Does little if the store is already open for this user.
    final opened = await store.open(_userId(_ref.read(accountKeeperProvider)));
    if (opened case Refused(:final problem)) return Refused(problem);
    return await request(store);
  }

  Future<void> _save(Entitlements news) async {
    final repository = _ref.read(entitlementRepositoryProvider);
    final saved = await repository.load();
    // Without a connection the store repeats an answer from before.
    if (saved != null && news.checkedAt.isBefore(saved.checkedAt)) return;
    await repository.save(news);
  }

  /// Runs one job after the other, so that an old answer cannot replace a new
  /// one.
  Future<T> _inTurn<T>(Future<T> Function() job) {
    final result = _lastJob.then((_) => job());
    // Whoever waits for the result gets the error. The next job still runs.
    _lastJob = result.then((_) {}, onError: (_, _) {});
    return result;
  }
}
