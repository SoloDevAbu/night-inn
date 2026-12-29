import 'dart:async';

import 'package:night_inn/domain/core/utc.dart';
import 'package:night_inn/domain/entitlement/entitlements.dart';
import 'package:night_inn/features/paywall/plus_store.dart';

/// A store in memory, where nobody pays. For tests, and for every debug build
/// without the RevenueCat key. It forgets everything when the app is closed.
final class FakeStore implements PlusStore {
  new({required this._now});

  static const offers = [
    PlanOffer(
      period: PlanPeriod.yearly,
      price: r'$29.99',
      monthlyPrice: r'$2.50',
      trial: FreeTrial(7, TrialUnit.day),
    ),
    PlanOffer(
      period: PlanPeriod.monthly,
      price: r'$4.99',
      trial: FreeTrial(7, TrialUnit.day),
    ),
  ];

  final UtcClock _now;
  final _changes = StreamController<Entitlements>.broadcast();

  /// What the store sells.
  List<PlanOffer> plans = offers;

  /// What the phone's Google account has bought.
  Subscription? bought;

  /// What the next [buy] answers in place of selling something.
  StoreReply<Entitlements>? nextBuy;

  /// Makes every request fail.
  StoreProblem? problem;

  /// Makes only bringing purchases along to a new user fail.
  StoreProblem? syncProblem;

  /// What was asked, in order.
  final log = <String>[];

  /// Whether [bought] is known to belong to this user yet. A new installation
  /// has to restore it first.
  bool isKnown = true;
  String? _userId;

  @override
  bool get isPractice => true;

  @override
  Stream<Entitlements> get changes => _changes.stream;

  Entitlements get _entitlements =>
      Entitlements(checkedAt: _now(), subscription: isKnown ? bought : null);

  /// What happens when something changes in Google Play itself.
  void announce(Subscription? subscription) {
    bought = subscription;
    _changes.add(_entitlements);
  }

  StoreReply<T> _answer<T>(String name, T Function() work) {
    log.add(name);
    if (problem case final problem?) return Refused(problem);
    return Answer(work());
  }

  @override
  Future<StoreReply<void>> open(
    String? userId, {
    required bool bringAlong,
  }) async {
    final opened = _answer('open $userId', () {
      if (userId == null || userId == _userId) return;
      if (_userId != null) {
        // Like the real one, it says at once that the new user has nothing.
        isKnown = false;
        _changes.add(_entitlements);
      }
      _userId = userId;
    });
    if (!bringAlong || opened is! Answer) return opened;
    if (syncProblem case final problem?) return Refused(problem);
    return _answer('bring along', () => isKnown = true);
  }

  @override
  Future<StoreReply<List<PlanOffer>>> loadPlans() async =>
      _answer('plans', () => plans);

  @override
  Future<StoreReply<Entitlements>> buy(PlanOffer plan) async {
    if (nextBuy case final reply?) {
      log.add('buy ${plan.period.name}');
      nextBuy = null;
      return reply;
    }
    return _answer('buy ${plan.period.name}', () {
      final now = _now();
      bought = switch ((plan.trial, plan.period)) {
        (final trial?, _) => Subscription(
          kind: PlanKind.trial,
          expiresAt: switch (trial.unit) {
            TrialUnit.day => now.add(Duration(days: trial.count)),
            TrialUnit.month => _later(now, months: trial.count),
            TrialUnit.year => _later(now, months: 12 * trial.count),
          },
        ),
        (null, PlanPeriod.monthly) => Subscription(
          kind: PlanKind.monthly,
          expiresAt: _later(now, months: 1),
        ),
        (null, PlanPeriod.yearly) => Subscription(
          kind: PlanKind.yearly,
          expiresAt: _later(now, months: 12),
        ),
      };
      isKnown = true;
      return _entitlements;
    });
  }

  static DateTime _later(DateTime at, {required int months}) =>
      at.copyWith(month: at.month + months);

  @override
  Future<StoreReply<Entitlements>> load() async =>
      _answer('load', () => _entitlements);

  @override
  Future<StoreReply<Entitlements>> restore() async => _answer('restore', () {
    isKnown = true;
    return _entitlements;
  });
}
