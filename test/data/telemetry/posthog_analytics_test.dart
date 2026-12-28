import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/posthog_analytics.dart';
import 'package:night_inn/domain/entitlement/entitlements.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:posthog_flutter/posthog_flutter.dart';

/// Every event the app can make.
final List<AnalyticsEvent> _allEvents = [
  const AnalyticsEvent.appOpened(),
  const AnalyticsEvent.onboardingFinished(),
  AnalyticsEvent.nightStarted(blocking: true, recording: false, alarm: true),
  for (final end in NightEnd.values) AnalyticsEvent.nightFinished(end),
  const AnalyticsEvent.emergencyUnlockUsed(),
  for (final rarity in Rarity.values) AnalyticsEvent.guestArrived(rarity),
  const AnalyticsEvent.damageRepaired(),
  for (final area in AreaId.values) AnalyticsEvent.areaOpened(area),
  const AnalyticsEvent.decorationPlaced(),
  const AnalyticsEvent.questFinished(),
  const AnalyticsEvent.friendAdded(),
  const AnalyticsEvent.giftSent(),
  for (final format in RevealFormat.values) AnalyticsEvent.revealShared(format),
  const AnalyticsEvent.paywallShown(),
  for (final plan in PlanKind.values) AnalyticsEvent.subscriptionStarted(plan),
];

/// What the Android side adds to every event before the filter sees it.
const _addedByAndroid = <String, Object>{
  r'$app_version': '0.1.0',
  r'$os_name': 'Android',
  r'$device_name': 'Dana’s phone',
  r'$device_model': 'Pixel 9',
  r'$locale': 'en-IN',
  r'$timezone': 'Asia/Kolkata',
  r'$network_carrier': 'Some carrier',
  r'$screen_name': 'home',
  r'$session_id': '0198',
};

final class _FakeSharingId implements SharingId {
  int _count = 1;

  @override
  Future<String> load() async => 'ours-$_count';

  @override
  Future<void> forget() async => _count++;
}

void main() {
  final messenger =
      TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  const channel = MethodChannel('posthog_flutter');
  late _FakeSharingId ids;
  late PostHogAnalytics service;
  late List<MethodCall> calls;

  setUp(() {
    calls = [];
    ids = _FakeSharingId();
    service = PostHogAnalytics(
      projectToken: 'phc_test',
      host: 'https://example.com',
      ids: ids,
    );
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method != 'buildEvent') return null;
      final build = call.arguments as Map<Object?, Object?>;
      return {
        'event': build['eventName'],
        'uuid': 'uuid-1',
        'distinctId': 'made-by-posthog',
        'timestamp': 0,
        'properties': {
          ...?build['properties'] as Map<Object?, Object?>?,
          ..._addedByAndroid,
        },
        'options': {'process_person_profile': false},
      };
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  });

  Map<Object?, Object?> argumentsOf(String method) =>
      calls.singleWhere((call) => call.method == method).arguments
          as Map<Object?, Object?>;

  test('starts with everything automatic switched off', () async {
    await service.start();

    final config = argumentsOf('setup');
    expect(config, containsPair('host', 'https://example.com'));
    expect(config, containsPair('personProfiles', 'never'));
    expect(config, containsPair('disableGeoIp', true));
    for (final automatic in [
      'captureApplicationLifecycleEvents',
      'preloadFeatureFlags',
      'sendFeatureFlagEvents',
      'sessionReplay',
      'surveys',
      'capturePushNotificationSubscriptions',
      'capturePushNotificationOpened',
    ]) {
      expect(config, containsPair(automatic, false), reason: automatic);
    }
    final errors = config['errorTrackingConfig']! as Map<Object?, Object?>;
    for (final MapEntry(:key, :value) in errors.entries) {
      if ('$key'.startsWith('capture')) {
        expect(value, isFalse, reason: '$key');
      }
    }
  });

  test('every event arrives with only what is allowed', () async {
    await service.start();
    for (final event in _allEvents) {
      calls.clear();
      await service.send(event);

      final sent = argumentsOf('sendBuiltEvent');
      expect(sent['event'], event.name);
      expect(sent['distinctId'], 'ours-1');
      expect(sent['properties'], {
        ...event.fields,
        r'$app_version': '0.1.0',
        r'$os_name': 'Android',
        r'$ip': '0.0.0.0',
        r'$geoip_disable': true,
      });
      expect(sent['options'], {'process_person_profile': false});
    }
  });

  test('the list has no event that the app cannot make', () {
    expect({
      for (final event in _allEvents) event.name,
    }, allowedAnalyticsFields.keys.toSet());
  });

  test('sharing again later uses another id', () async {
    await service.start();
    await service.stop();
    // reset() would send a request that links the old id to the new one.
    expect(calls.map((call) => call.method), ['setup', 'close']);

    await service.start();
    await service.send(const AnalyticsEvent.appOpened());
    expect(argumentsOf('sendBuiltEvent')['distinctId'], 'ours-2');
  });

  test('an event that comes after stopping is dropped', () async {
    await service.start();
    await service.stop();
    await service.send(const AnalyticsEvent.appOpened());
    expect(calls.map((call) => call.method), isNot(contains('sendBuiltEvent')));
  });

  group('refuses', () {
    setUp(() => service.start());

    PostHogEvent? filter(String name, [Map<String, Object>? properties]) =>
        service.keepOnlyAllowed(
          PostHogEvent(event: name, properties: properties),
        );

    test('events that are not on the list', () {
      for (final name in [
        'sleep_talk_recorded',
        r'$screen',
        r'$exception',
        'Application Opened',
      ]) {
        expect(filter(name), isNull, reason: name);
      }
    });

    test('fields that are not on the list', () {
      for (final field in [
        'transcript',
        'audio',
        'app_name',
        'inn_name',
        'hours_slept',
      ]) {
        expect(filter('app_opened', {field: 'x'}), isNull, reason: field);
      }
    });

    test('values that are not on the list', () {
      expect(filter('guest_arrived', {'rarity': 'rare'}), isNotNull);
      for (final value in <Object>[
        'I told you, the ducks are in the kitchen',
        'com.instagram.android',
        <int>[82, 73, 70, 70],
        7,
      ]) {
        expect(
          filter('guest_arrived', {'rarity': value}),
          isNull,
          reason: '$value',
        );
        expect(
          filter('night_started', {'recording': value}),
          isNull,
          reason: '$value',
        );
      }
    });

    test('facts about the person', () {
      final event = service.keepOnlyAllowed(
        PostHogEvent(
          event: 'app_opened',
          properties: {},
          userProperties: {'email': 'dana@example.com'},
          userPropertiesSetOnce: {'name': 'Dana'},
        ),
      );
      expect(event!.userProperties, isNull);
      expect(event.userPropertiesSetOnce, isNull);
    });
  });
}
