import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/entitlement/entitlements.dart';

enum PlanPeriod { monthly, yearly }

enum TrialUnit { day, month, year }

/// How long a new subscriber pays nothing.
final class FreeTrial extends Value {
  const new(this.count, this.unit);

  final int count;
  final TrialUnit unit;

  @override
  List<Object?> get props => [count, unit];
}

/// A plan as this user can buy it right now.
final class PlanOffer extends Value {
  const new({
    required this.period,
    required this.price,
    this.monthlyPrice,
    this.trial,
  });

  final PlanPeriod period;

  /// What one period costs, written by the store in the user's own currency.
  final String price;

  /// What a yearly plan costs in a month.
  final String? monthlyPrice;

  /// Null if there is none, or if the user already had one.
  final FreeTrial? trial;

  @override
  List<Object?> get props => [period, price, monthlyPrice, trial];
}

/// A decoration pack as this user can buy it right now.
final class PackOffer extends Value {
  const new({required this.packId, required this.price});

  final String packId;

  /// Written by the store in the user's own currency. Paid once.
  final String price;

  @override
  List<Object?> get props => [packId, price];
}

/// Why the store did not do what it was asked.
enum StoreProblem {
  /// No connection. Trying again later helps.
  offline,

  /// The user or the phone may not buy anything, such as without a Google
  /// account.
  notAllowed,

  /// The phone's Google account already has it. Restoring helps.
  alreadyOwned,

  /// Anything else.
  failed,
}

sealed class StoreReply<T> {
  const new();
}

final class Answer<T> extends StoreReply<T> {
  const new(this.value);

  final T value;
}

/// The user closed the store's own window.
final class Cancelled<T> extends StoreReply<T> {
  const new();
}

/// The user still has to pay, such as in cash at a shop. The purchase arrives
/// through [PlusStore.changes] later.
final class Pending<T> extends StoreReply<T> {
  const new();
}

final class Refused<T> extends StoreReply<T> {
  const new(this.problem);

  final StoreProblem problem;
}

/// Where the user buys things. RevenueCat, or a fake.
///
/// All answers about purchases are as the store last confirmed them, which can
/// be a while ago without a connection.
abstract interface class PlusStore {
  /// Whether this only pretends, so that no money is ever paid.
  bool get isPractice;

  /// What the user owns, each time the store has news. It has none before
  /// [open].
  Stream<Entitlements> get changes;

  /// Connects to the store for [userId], the user's id on our own server, or
  /// null without one. Call it before anything else, and again when the user
  /// changes.
  Future<StoreReply<void>> open(String? userId);

  /// Moves what the phone's Google account has bought to the user from [open].
  /// The store may know nothing about a new user before.
  Future<StoreReply<void>> bringAlong();

  Future<StoreReply<List<PlanOffer>>> loadPlans();

  Future<StoreReply<Entitlements>> buy(PlanOffer plan);

  /// The offers for [packIds], in that order. One that the store does not sell
  /// is left out.
  Future<StoreReply<List<PackOffer>>> loadPacks(List<String> packIds);

  Future<StoreReply<Entitlements>> buyPack(PackOffer pack);

  Future<StoreReply<Entitlements>> load();

  /// Looks for everything that the phone's Google account has ever bought, and
  /// moves it to the user from [open]. Can work where [bringAlong] does not.
  Future<StoreReply<Entitlements>> restore();
}
