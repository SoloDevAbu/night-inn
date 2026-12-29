import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:night_inn/domain/entitlement/entitlements.dart';
import 'package:night_inn/features/paywall/plus_store.dart';
import 'package:night_inn/features/paywall/store_products.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

/// Google Play through RevenueCat.
///
/// RevenueCat hears nothing before [open]. From then on it gets a random id or
/// our server's id for the user, what they bought, the country of their
/// Google Play, the versions of the app and Android, and the phone's model and
/// language. It gets no advertising id, and nothing about sleep or the inn.
final class RevenueCatStore implements PlusStore {
  new({required this._apiKey}) {
    _changes = StreamController.broadcast(
      onCancel: () => Purchases.removeCustomerInfoUpdateListener(_onChange),
    );
  }

  final String _apiKey;
  late final StreamController<Entitlements> _changes;
  bool _isOpen = false;

  /// The packages behind the offers from the last [loadPlans].
  final _packages = <PlanPeriod, Package>{};

  /// The products behind the offers from the last [loadPacks], by pack.
  final _packs = <String, StoreProduct>{};

  @override
  bool get isPractice => false;

  @override
  Stream<Entitlements> get changes => _changes.stream;

  void _onChange(CustomerInfo info) {
    if (entitlementsOf(info) case final news?) _changes.add(news);
  }

  @override
  Future<StoreReply<void>> open(String? userId) => _ask(() async {
    if (!_isOpen) {
      await Purchases.configure(
        PurchasesConfiguration(_apiKey)
          ..appUserID = userId
          ..deviceIdentifierCollectionMode =
              DeviceIdentifierCollectionMode.manualOnly
          ..entitlementVerificationMode =
              EntitlementVerificationMode.informational,
      );
      _isOpen = true;
      Purchases.addCustomerInfoUpdateListener(_onChange);
      // Without a user on our server, the purchases stay with the last one.
    } else if (userId != null && userId != await Purchases.appUserID) {
      await Purchases.logIn(userId);
    }
  });

  @override
  Future<StoreReply<void>> bringAlong() =>
      _ask(Purchases.syncPurchasesForResult);

  @override
  Future<StoreReply<List<PlanOffer>>> loadPlans() => _ask(() async {
    final packages = (await Purchases.getOfferings()).current;
    _packages.clear();
    for (final package in packages?.availablePackages ?? const <Package>[]) {
      final id = StoreProducts.withoutBasePlan(package.storeProduct.identifier);
      if (_periods[id] case final period?) _packages[period] = package;
    }
    if (_packages.isEmpty) {
      throw PlatformException(
        code: '${PurchasesErrorCode.configurationError.index}',
      );
    }
    return [
      for (final period in [PlanPeriod.yearly, PlanPeriod.monthly])
        if (_packages[period]?.storeProduct case final product?)
          PlanOffer(
            period: period,
            price: product.priceString,
            monthlyPrice: period == PlanPeriod.yearly
                ? product.pricePerMonthString
                : null,
            trial: _trialOf(product.defaultOption?.freePhase?.billingPeriod),
          ),
    ];
  });

  static const Map<String, PlanPeriod> _periods = {
    StoreProducts.monthly: PlanPeriod.monthly,
    StoreProducts.yearly: PlanPeriod.yearly,
  };

  static FreeTrial? _trialOf(Period? period) => switch (period) {
    Period(unit: PeriodUnit.day, :final value) => FreeTrial(
      value,
      TrialUnit.day,
    ),
    Period(unit: PeriodUnit.week, :final value) => FreeTrial(
      value * 7,
      TrialUnit.day,
    ),
    Period(unit: PeriodUnit.month, :final value) => FreeTrial(
      value,
      TrialUnit.month,
    ),
    Period(unit: PeriodUnit.year, :final value) => FreeTrial(
      value,
      TrialUnit.year,
    ),
    _ => null,
  };

  @override
  Future<StoreReply<Entitlements>> buy(PlanOffer plan) async {
    final package = _packages[plan.period];
    // The store stopped selling it since the user saw the offer.
    if (package == null) return const Refused(StoreProblem.failed);
    return await _askForInfo(() async {
      // Takes the default option of the package, whose trial the offer shows.
      final result = await Purchases.purchase(PurchaseParams.package(package));
      return result.customerInfo;
    });
  }

  @override
  Future<StoreReply<List<PackOffer>>> loadPacks(List<String> packIds) =>
      _ask(() async {
        final products = await Purchases.getProducts([
          for (final id in packIds) '${StoreProducts.packPrefix}$id',
        ], productCategory: ProductCategory.nonSubscription);
        _packs
          ..clear()
          ..addAll({
            for (final product in products)
              if (product.identifier.startsWith(StoreProducts.packPrefix))
                product.identifier.substring(StoreProducts.packPrefix.length):
                    product,
          });
        if (_packs.isEmpty) {
          throw PlatformException(
            code: '${PurchasesErrorCode.configurationError.index}',
          );
        }
        return [
          for (final id in packIds)
            if (_packs[id] case final product?)
              PackOffer(packId: id, price: product.priceString),
        ];
      });

  @override
  Future<StoreReply<Entitlements>> buyPack(PackOffer pack) async {
    final product = _packs[pack.packId];
    // The store stopped selling it since the user saw the offer.
    if (product == null) return const Refused(StoreProblem.failed);
    return await _askForInfo(() async {
      final result = await Purchases.purchase(
        PurchaseParams.storeProduct(product),
      );
      return result.customerInfo;
    });
  }

  @override
  Future<StoreReply<Entitlements>> load() =>
      _askForInfo(Purchases.getCustomerInfo);

  @override
  Future<StoreReply<Entitlements>> restore() =>
      _askForInfo(Purchases.restorePurchases);

  Future<StoreReply<Entitlements>> _askForInfo(
    Future<CustomerInfo> Function() request,
  ) => _ask(() async {
    final entitlements = entitlementsOf(await request());
    if (entitlements == null) {
      throw PlatformException(
        code: '${PurchasesErrorCode.unexpectedBackendResponseError.index}',
      );
    }
    return entitlements;
  });

  Future<StoreReply<T>> _ask<T>(Future<T> Function() request) async {
    try {
      return Answer(await request());
    } on PlatformException catch (error) {
      final code = PurchasesErrorHelper.getErrorCode(error);
      switch (code) {
        case PurchasesErrorCode.purchaseCancelledError:
          return const Cancelled();
        case PurchasesErrorCode.paymentPendingError:
          return const Pending();
        case PurchasesErrorCode.networkError:
        case PurchasesErrorCode.offlineConnectionError:
        case PurchasesErrorCode.productRequestTimeout:
        case PurchasesErrorCode.apiEndpointBlocked:
          return const Refused(StoreProblem.offline);
        case PurchasesErrorCode.purchaseNotAllowedError:
        case PurchasesErrorCode.insufficientPermissionsError:
          return const Refused(StoreProblem.notAllowed);
        case PurchasesErrorCode.productAlreadyPurchasedError:
        case PurchasesErrorCode.receiptAlreadyInUseError:
        case PurchasesErrorCode.receiptInUseByOtherSubscriberError:
          return const Refused(StoreProblem.alreadyOwned);
        // Any other code gets the same treatment, also new ones.
        // ignore: no_default_cases
        default:
          FlutterError.reportError(
            FlutterErrorDetails(
              // Leaves out the message, which could name the user.
              exception: StateError('The store failed with ${code.name}'),
              library: 'night_inn',
            ),
          );
          return const Refused(StoreProblem.failed);
      }
    }
  }
}

/// What the user owns according to [info]. Null if the answer was changed on
/// its way.
@visibleForTesting
Entitlements? entitlementsOf(CustomerInfo info) {
  if (info.entitlements.verification == VerificationResult.failed) return null;
  // By the store's clock. An answer from the phone's cache has an old one.
  final checkedAt = DateTime.parse(info.requestDate).toUtc();
  return Entitlements(
    checkedAt: checkedAt,
    subscription: switch (info.entitlements.all[StoreProducts.entitlement]) {
      null => null,
      final plus => Subscription(
        kind: _kindOf(plus),
        expiresAt: _endOf(plus, info, checkedAt),
      ),
    },
    packIds: {
      for (final StoreTransaction(:productIdentifier)
          in info.nonSubscriptionTransactions)
        if (productIdentifier.startsWith(StoreProducts.packPrefix))
          productIdentifier.substring(StoreProducts.packPrefix.length),
    },
  );
}

PlanKind _kindOf(EntitlementInfo plus) {
  if (plus.periodType == PeriodType.trial) return PlanKind.trial;
  final product = StoreProducts.withoutBasePlan(plus.productIdentifier);
  return product == StoreProducts.yearly ? PlanKind.yearly : PlanKind.monthly;
}

DateTime _endOf(EntitlementInfo plus, CustomerInfo info, DateTime checkedAt) {
  // A gift without an end. Each later check moves this on.
  if (plus.expirationDate == null) {
    return checkedAt.add(const Duration(days: 365));
  }
  final end = DateTime.parse(plus.expirationDate!).toUtc();
  final product = StoreProducts.withoutBasePlan(plus.productIdentifier);
  for (final subscription in info.subscriptionsByProductIdentifier.values) {
    if (StoreProducts.withoutBasePlan(subscription.productIdentifier) !=
            product ||
        subscription.refundedAt != null) {
      continue;
    }
    // While Google waits for a payment that failed, the plan goes on.
    if (subscription.gracePeriodExpiresDate case final date?) {
      final grace = DateTime.parse(date).toUtc();
      if (grace.isAfter(end)) return grace;
    }
  }
  return end;
}
