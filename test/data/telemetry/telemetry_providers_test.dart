import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/error_hooks.dart';
import 'package:night_inn/data/telemetry/telemetry.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
import 'package:night_inn/data/telemetry/telemetry_service.dart';

import '../../support/app_harness.dart';
import 'fake_telemetry_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeTelemetryService<AnalyticsEvent> analytics;
  late FakeTelemetryService<CrashReport> crashes;

  /// The real app, with every feature that runs from the start.
  Future<ProviderContainer> start({
    Map<String, Object> preferences = const {},
  }) async {
    // Keeps errors that are part of a test from failing it.
    final before = FlutterError.onError;
    FlutterError.onError = (_) {};
    addTearDown(() => FlutterError.onError = before);
    analytics = FakeTelemetryService();
    crashes = FakeTelemetryService();
    return await createTestContainer(
      preferences: preferences,
      overrides: [
        analyticsServiceProvider.overrideWithValue(analytics),
        crashServiceProvider.overrideWithValue(crashes),
      ],
    );
  }

  void raise(Object error) => FlutterError.reportError(
    FlutterErrorDetails(exception: error, stack: StackTrace.current),
  );

  test('a new user shares nothing', () async {
    final container = await start();
    raise(StateError('x'));
    await container.read(telemetryProvider).idle;

    expect(container.read(shareUsageProvider), isFalse);
    expect(container.read(shareCrashesProvider), isFalse);
    expect(analytics.log, isEmpty);
    expect(crashes.log, isEmpty);
  });

  test('a saved yes counts from the start of the app', () async {
    final container = await start(
      preferences: {'telemetry.usage': true, 'telemetry.crashes': true},
    );
    raise(StateError('x'));
    await container.read(telemetryProvider).idle;

    expect(analytics.log, ['start', const AnalyticsEvent.appOpened()]);
    expect(crashes.sent.single.error, isStateError);
  });

  test('the choice takes effect at once', () async {
    final container = await start();
    final telemetry = container.read(telemetryProvider);
    await container.read(shareUsageProvider.notifier).set(true);
    telemetry.track(const AnalyticsEvent.giftSent());
    await telemetry.idle;
    await container.read(shareUsageProvider.notifier).set(false);
    telemetry.track(const AnalyticsEvent.giftSent());
    await telemetry.idle;

    expect(analytics.log, ['start', const AnalyticsEvent.giftSent(), 'stop']);
  });

  test(
    'errors outside widgets are reported and still handled as before',
    () async {
      final seen = <Object>[];
      final dispatcher = PlatformDispatcher.instance;
      final before = dispatcher.onError;
      dispatcher.onError = (error, _) {
        seen.add(error);
        return true;
      };
      addTearDown(() => dispatcher.onError = before);
      final container = await start(preferences: {'telemetry.crashes': true});
      final error = StateError('x');

      expect(dispatcher.onError!(error, StackTrace.current), isTrue);
      await container.read(telemetryProvider).idle;
      expect(crashes.sent.single.error, error);
      expect(seen, [error]);
    },
  );

  test('switched off, errors are no longer reported', () async {
    final container = await start(preferences: {'telemetry.crashes': true});
    await container.read(shareCrashesProvider.notifier).set(false);
    raise(StateError('x'));
    await container.read(telemetryProvider).idle;
    expect(crashes.sent, isEmpty);
  });

  test('the handlers are given back when the app ends', () async {
    final container = await start();
    final flutter = FlutterError.onError;
    final platform = PlatformDispatcher.instance.onError;

    await container.read(shareCrashesProvider.notifier).set(true);
    expect(FlutterError.onError, isNot(flutter));
    expect(PlatformDispatcher.instance.onError, isNot(platform));
    container.dispose();
    expect(FlutterError.onError, flutter);
    expect(PlatformDispatcher.instance.onError, platform);
  });

  test('off and on again works below handlers of others', () async {
    final container = await start(preferences: {'telemetry.crashes': true});
    final dispatcher = PlatformDispatcher.instance;
    final flutter = FlutterError.onError!;
    final platform = dispatcher.onError!;
    addTearDown(() => dispatcher.onError = null);
    var onTop = 0;
    FlutterError.onError = (details) {
      onTop++;
      flutter(details);
    };
    dispatcher.onError = (error, stack) {
      onTop++;
      return platform(error, stack);
    };

    final share = container.read(shareCrashesProvider.notifier);
    await share.set(false);
    await share.set(true);
    raise(StateError('x'));
    dispatcher.onError!(ArgumentError('x'), StackTrace.current);
    await container.read(telemetryProvider).idle;

    expect(onTop, 2);
    expect(crashes.sent.map((report) => report.error), [
      isStateError,
      isArgumentError,
    ]);
  });

  test('hooks that were removed are not put back', () {
    final flutter = FlutterError.onError;
    addTearDown(() => FlutterError.onError = flutter);
    var seen = 0;
    FlutterError.onError = (_) => seen++;
    final hooks = ErrorHooks(
      Telemetry(
        analytics: FakeTelemetryService(),
        crashes: FakeTelemetryService(),
      ),
    )..install();
    final ours = FlutterError.onError!;
    var onTop = 0;
    FlutterError.onError = (details) {
      onTop++;
      ours(details);
    };
    hooks
      ..remove()
      ..install();

    raise(StateError('x'));
    expect((onTop, seen), (1, 1));
  });

  test('the random id lasts until sharing stops', () async {
    final container = await start();
    final ids = container.read(savedSharingIdProvider);
    final first = await ids.load();
    expect(first, isNotEmpty);
    expect(await ids.load(), first);
    expect(container.read(settingsStoreProvider).read('telemetry.id'), first);

    await ids.forget();
    expect(container.read(settingsStoreProvider).read('telemetry.id'), '');
    expect(await ids.load(), isNot(first));
  });

  test('an id left over from a killed app is forgotten', () async {
    final container = await start(preferences: {'telemetry.id': 'old'});
    await pumpEventQueue();
    expect(container.read(sharingIdProvider), '');
  });

  test('a build without keys talks to no service', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    expect(
      container.read(analyticsServiceProvider),
      isA<MissingTelemetryService<AnalyticsEvent>>(),
    );
    expect(
      container.read(crashServiceProvider),
      isA<MissingTelemetryService<CrashReport>>(),
    );
  });
}
