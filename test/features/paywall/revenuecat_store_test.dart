import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/entitlement/entitlements.dart';
import 'package:night_inn/features/paywall/fake_store.dart';
import 'package:night_inn/features/paywall/plus_store.dart';
import 'package:night_inn/features/paywall/revenuecat_store.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

const _channel = MethodChannel('purchases_flutter');

/// What the plugin's Android side sends about a customer.
Map<String, Object?> _customer({
  String product = 'plus_yearly',
  String periodType = 'NORMAL',
  String? expires = '2027-12-28T16:00:00.000Z',
  bool isActive = true,
  bool hasPlan = true,
  String verification = 'VERIFIED',
  List<String> bought = const [],
  String? graceEnds,
  String? refundedAt,
}) {
  final plus = {
    'identifier': 'plus',
    'isActive': isActive,
    'willRenew': true,
    'latestPurchaseDate': '2026-12-28T16:00:00.000Z',
    'originalPurchaseDate': '2026-12-28T16:00:00.000Z',
    'productIdentifier': product,
    'isSandbox': false,
    'periodType': periodType,
    'expirationDate': expires,
    'verification': verification,
  };
  return {
    'entitlements': {
      'all': {if (hasPlan) 'plus': plus, 'other': plus},
      'active': {if (hasPlan && isActive) 'plus': plus},
      'verification': verification,
    },
    'allPurchaseDates': <String, String?>{},
    'activeSubscriptions': <String>[],
    'allPurchasedProductIdentifiers': <String>[],
    'nonSubscriptionTransactions': [
      for (final id in bought)
        {
          'transactionIdentifier': 'a',
          'productIdentifier': id,
          'purchaseDate': '2026-12-28T16:00:00.000Z',
        },
    ],
    'firstSeen': '2026-12-28T16:00:00.000Z',
    'originalAppUserId': 'ann',
    'allExpirationDates': <String, String?>{},
    'requestDate': '2026-12-28T16:00:00.000Z',
    'subscriptionsByProductIdentifier': {
      if (hasPlan)
        product: {
          'productIdentifier': product,
          'purchaseDate': '2026-12-28T16:00:00.000Z',
          'isSandbox': false,
          'isActive': isActive,
          'willRenew': true,
          'gracePeriodExpiresDate': graceEnds,
          'refundedAt': refundedAt,
        },
    },
  };
}

final _checkedAt = DateTime.utc(2026, 12, 28, 16);

Map<String, Object?> _package(String id, {String? trial}) => {
  'identifier': id,
  'packageType': 'CUSTOM',
  'presentedOfferingContext': {'offeringIdentifier': 'default'},
  'product': {
    'identifier': id,
    'description': '',
    'title': '',
    'price': 1999,
    'priceString': '₹1,999.00',
    'currencyCode': 'INR',
    'pricePerMonthString': '₹166.58',
    'defaultOption': {
      'id': 'base',
      'storeProductId': id,
      'productId': id,
      'pricingPhases': <Object>[],
      'tags': <String>[],
      'isBasePlan': trial == null,
      'isPrepaid': false,
      if (trial != null)
        'freePhase': {
          'billingPeriod': {
            'unit': trial.split(' ').last,
            'value': int.parse(trial.split(' ').first),
            'iso8601': 'P1W',
          },
          'price': {
            'formatted': 'Free',
            'amountMicros': 0,
            'currencyCode': 'INR',
          },
        },
    },
  },
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late List<MethodCall> calls;
  late Map<String, Object?> answers;
  late RevenueCatStore store;

  setUp(() {
    calls = [];
    answers = {
      'getAppUserID': 'ann',
      'getCustomerInfo': _customer(),
      'restorePurchases': _customer(),
      'syncPurchasesForResult': _customer(),
      'logIn': {'customerInfo': _customer(), 'created': false},
      'getOfferings': {
        'all': <String, Object?>{},
        'current': {
          'identifier': 'default',
          'serverDescription': '',
          'metadata': <String, Object>{},
          'availablePackages': [
            _package('tip'),
            _package('plus_monthly:monthly'),
            _package('plus_yearly:yearly', trial: '1 WEEK'),
          ],
        },
      },
    };
    messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      final answer = answers[call.method];
      if (answer is PlatformException) throw answer;
      return answer;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(_channel, null));
    store = RevenueCatStore(apiKey: 'goog_key');
  });

  PlatformException failure(PurchasesErrorCode code) =>
      PlatformException(code: '${code.index}', message: 'about ann');

  test('starts once, without device identifiers', () async {
    await store.open('ann');
    await store.open('ann');
    final setup = calls.singleWhere((call) => call.method == 'setupPurchases');
    final arguments = setup.arguments as Map;
    expect(arguments, containsPair('apiKey', 'goog_key'));
    expect(arguments, containsPair('appUserId', 'ann'));
    expect(
      arguments,
      containsPair('deviceIdentifierCollectionMode', 'MANUAL_ONLY'),
    );
    expect(
      arguments,
      containsPair('entitlementVerificationMode', 'INFORMATIONAL'),
    );
    expect(arguments, containsPair('diagnosticsEnabled', false));
    expect(calls.map((call) => call.method), isNot(contains('logIn')));
  });

  test('purchases move along to another user, but not to nobody', () async {
    await store.open('ann');
    await store.open(null);
    expect(calls.map((call) => call.method), isNot(contains('logIn')));
    expect(calls.map((call) => call.method), isNot(contains('logOut')));

    await store.open('ben');
    await store.bringAlong();
    expect(calls.map((call) => call.method).toList().reversed.take(2), [
      'syncPurchasesForResult',
      'logIn',
    ]);
    expect(calls[calls.length - 2].arguments, containsPair('appUserID', 'ben'));
  });

  test('brings purchases along again if that failed before', () async {
    await store.open('ann');
    answers['syncPurchasesForResult'] = failure(
      PurchasesErrorCode.networkError,
    );
    await store.open('ben');
    final failed = await store.bringAlong();
    expect((failed as Refused).problem, StoreProblem.offline);

    // The plugin remembers the user even though the second step failed.
    answers
      ..['getAppUserID'] = 'ben'
      ..['syncPurchasesForResult'] = _customer();
    calls.clear();
    await store.open('ben');
    expect(await store.bringAlong(), isA<Answer<void>>());
    expect(calls.map((call) => call.method), [
      'getAppUserID',
      'syncPurchasesForResult',
    ]);
  });

  test('brings purchases along when it starts with a new user', () async {
    await store.open('ben');
    await store.bringAlong();
    expect(calls.last.method, 'syncPurchasesForResult');
  });

  test('offers the plans that it knows, yearly first', () async {
    await store.open(null);
    final reply = await store.loadPlans() as Answer<List<PlanOffer>>;
    expect(reply.value, const [
      PlanOffer(
        period: PlanPeriod.yearly,
        price: '₹1,999.00',
        monthlyPrice: '₹166.58',
        trial: FreeTrial(7, TrialUnit.day),
      ),
      PlanOffer(period: PlanPeriod.monthly, price: '₹1,999.00'),
    ]);
  });

  test('buys the package behind an offer', () async {
    await store.open(null);
    final plans = await store.loadPlans() as Answer<List<PlanOffer>>;
    answers['purchasePackage'] = {
      'customerInfo': _customer(product: 'plus_monthly'),
      'transaction': {
        'transactionIdentifier': 'a',
        'productIdentifier': 'plus_monthly',
        'purchaseDate': '2026-12-28T16:00:00.000Z',
      },
    };
    final reply = await store.buy(plans.value.last);
    expect(
      (reply as Answer<Entitlements>).value.subscription?.kind,
      PlanKind.monthly,
    );
    expect(calls.last.method, 'purchasePackage');
    expect('${calls.last.arguments}', contains('plus_monthly:monthly'));
  });

  Map<String, Object?> pack(String id, String price) => {
    'identifier': id,
    'description': '',
    'title': '',
    'price': 249,
    'priceString': price,
    'currencyCode': 'INR',
    'productCategory': 'NON_SUBSCRIPTION',
  };

  test('offers packs in the order asked for, and buys one', () async {
    answers
      ..['getProductInfo'] = [
        pack('pack_garden', '₹199.00'),
        pack('pack_spooky', '₹249.00'),
      ]
      ..['purchaseProduct'] = {
        'customerInfo': _customer(hasPlan: false, bought: ['pack_spooky']),
        'transaction': {
          'transactionIdentifier': 'a',
          'productIdentifier': 'pack_spooky',
          'purchaseDate': '2026-12-28T16:00:00.000Z',
        },
      };
    await store.open(null);
    final reply = await store.loadPacks(['spooky', 'missing', 'garden']);
    expect(calls.last.arguments, {
      'productIdentifiers': ['pack_spooky', 'pack_missing', 'pack_garden'],
      'type': 'nonSubscription',
    });
    final offers = (reply as Answer<List<PackOffer>>).value;
    expect(offers, const [
      PackOffer(packId: 'spooky', price: '₹249.00'),
      PackOffer(packId: 'garden', price: '₹199.00'),
    ]);

    final bought = await store.buyPack(offers.first);
    expect((bought as Answer<Entitlements>).value.packIds, {'spooky'});
    expect(calls.last.method, 'purchaseProduct');
    // Google Play stopped selling it while the offer was on the screen.
    expect(
      await store.buyPack(const PackOffer(packId: 'gone', price: '₹1.00')),
      isA<Refused<Entitlements>>(),
    );
    expect(
      calls.last.arguments,
      allOf(
        containsPair('productIdentifier', 'pack_spooky'),
        containsPair('type', 'nonSubscription'),
      ),
    );
  });

  test('refuses a plan that is no longer sold', () async {
    await store.open(null);
    // Nothing was loaded, as if the plan had gone since.
    final reply = await store.buy(FakeStore.offers.first);
    expect((reply as Refused).problem, StoreProblem.failed);
    expect(
      calls.map((call) => call.method),
      isNot(contains('purchasePackage')),
    );
  });

  test('passes on news from the store', () async {
    await store.open(null);
    final news = store.changes.first;
    await messenger.handlePlatformMessage(
      _channel.name,
      _channel.codec.encodeMethodCall(
        MethodCall('Purchases-CustomerInfoUpdated', _customer()),
      ),
      (_) {},
    );
    expect((await news).subscription?.kind, PlanKind.yearly);
  });

  test('says what went wrong', () async {
    await store.open(null);
    for (final (code, problem) in [
      (PurchasesErrorCode.networkError, StoreProblem.offline),
      (PurchasesErrorCode.offlineConnectionError, StoreProblem.offline),
      (PurchasesErrorCode.purchaseNotAllowedError, StoreProblem.notAllowed),
      (
        PurchasesErrorCode.productAlreadyPurchasedError,
        StoreProblem.alreadyOwned,
      ),
    ]) {
      answers['getCustomerInfo'] = failure(code);
      final reply = await store.load();
      expect((reply as Refused).problem, problem, reason: code.name);
    }
    answers['getCustomerInfo'] = failure(
      PurchasesErrorCode.purchaseCancelledError,
    );
    expect(await store.load(), isA<Cancelled<Entitlements>>());
    answers['getCustomerInfo'] = failure(
      PurchasesErrorCode.paymentPendingError,
    );
    expect(await store.load(), isA<Pending<Entitlements>>());
  });

  test('reports a problem of the setup without its message', () async {
    final reports = <FlutterErrorDetails>[];
    final before = FlutterError.onError;
    FlutterError.onError = reports.add;
    addTearDown(() => FlutterError.onError = before);

    answers['getCustomerInfo'] = failure(PurchasesErrorCode.configurationError);
    final reply = await store.load();
    // Nothing to sell is a problem of the setup too.
    answers['getOfferings'] = {'all': <String, Object?>{}, 'current': null};
    final plans = await store.loadPlans();
    answers['getProductInfo'] = <Object>[];
    final packs = await store.loadPacks(['spooky']);
    FlutterError.onError = before;

    expect((reply as Refused).problem, StoreProblem.failed);
    expect((plans as Refused).problem, StoreProblem.failed);
    expect((packs as Refused).problem, StoreProblem.failed);
    expect(reports, hasLength(3));
    expect('${reports.first.exception}', contains('configurationError'));
    expect('${reports.first.exception}', isNot(contains('ann')));
  });

  group('entitlementsOf', () {
    Entitlements? read(Map<String, Object?> json) =>
        entitlementsOf(CustomerInfo.fromJson(json));

    test('reads plans and packs', () {
      expect(
        read(_customer(bought: ['pack_spooky', 'tip'])),
        Entitlements(
          checkedAt: _checkedAt,
          subscription: Subscription(
            kind: PlanKind.yearly,
            expiresAt: DateTime.utc(2027, 12, 28, 16),
          ),
          packIds: const {'spooky'},
        ),
      );
      PlanKind? kind(String product, [String period = 'NORMAL']) =>
          read(_customer(product: product, periodType: period))
              ?.subscription
              ?.kind;
      expect(kind('plus_yearly:yearly'), PlanKind.yearly);
      expect(kind('plus_monthly:monthly'), PlanKind.monthly);
      expect(kind('plus_yearly', 'TRIAL'), PlanKind.trial);
    });

    test('ignores an entitlement with another name', () {
      expect(read(_customer(hasPlan: false))?.subscription, isNull);
    });

    test('believes nothing that was changed on its way', () {
      expect(read(_customer(verification: 'FAILED')), isNull);
    });

    test('a plan that is over is not Plus', () {
      final over = read(
        _customer(expires: '2026-12-28T15:00:00.000Z', isActive: false),
      )!;
      expect(over.isPremiumAt(_checkedAt), isFalse);
    });

    test('goes on while Google waits for a payment', () {
      Entitlements waiting({String? refundedAt}) => read(
        _customer(
          product: 'plus_monthly:monthly',
          expires: '2026-12-28T15:00:00.000Z',
          isActive: false,
          graceEnds: '2026-12-31T15:00:00.000Z',
          refundedAt: refundedAt,
        ),
      )!;
      expect(waiting().isPremiumAt(_checkedAt), isTrue);
      expect(waiting().subscription?.expiresAt, DateTime.utc(2026, 12, 31, 15));
      expect(
        waiting(refundedAt: '2026-12-28T15:00:00.000Z').isPremiumAt(_checkedAt),
        isFalse,
      );
    });

    test('an old grace period does not shorten a plan', () {
      final renewed = read(_customer(graceEnds: '2026-11-01T15:00:00.000Z'))!;
      expect(renewed.subscription?.expiresAt, DateTime.utc(2027, 12, 28, 16));
    });

    test('a gift without an end is Plus', () {
      final gift = read(_customer(expires: null))!;
      expect(
        gift.isPremiumAt(_checkedAt.add(const Duration(days: 300))),
        isTrue,
      );
    });
  });
}
