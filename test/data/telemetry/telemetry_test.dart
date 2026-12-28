import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/telemetry.dart';

import 'fake_telemetry_service.dart';

void main() {
  const event = AnalyticsEvent.appOpened();
  late FakeTelemetryService<AnalyticsEvent> analytics;
  late FakeTelemetryService<CrashReport> crashes;
  late Telemetry telemetry;

  setUp(() {
    analytics = FakeTelemetryService();
    crashes = FakeTelemetryService();
    telemetry = Telemetry(analytics: analytics, crashes: crashes);
  });

  test('without a yes nothing starts and nothing is sent', () async {
    telemetry
      ..shareUsage(on: false)
      ..shareCrashes(on: false)
      ..track(event)
      ..reportError(StateError('x'), StackTrace.current);
    await telemetry.idle;

    expect(analytics.log, isEmpty);
    expect(crashes.log, isEmpty);
  });

  test('each kind of sharing has its own yes', () async {
    telemetry
      ..shareUsage(on: true)
      ..track(event)
      ..reportError(StateError('x'), StackTrace.current);
    await telemetry.idle;

    expect(analytics.log, ['start', event]);
    expect(crashes.log, isEmpty);
  });

  test('switching off drops what still waits', () async {
    final started = Completer<void>();
    analytics.onStep = () => started.future;
    telemetry
      ..shareUsage(on: true)
      ..track(event)
      ..shareUsage(on: false)
      ..track(event);
    started.complete();
    await telemetry.idle;

    expect(analytics.log, ['start', 'stop']);
  });

  test('a failing service disturbs nobody', () async {
    analytics.onStep = () async => throw StateError('offline');
    telemetry
      ..shareUsage(on: true)
      ..track(event);
    await telemetry.idle;

    analytics.onStep = () async {};
    telemetry.track(event);
    await telemetry.idle;
    expect(analytics.log, [event]);
  });

  test('the same error is reported once', () async {
    final stack = StackTrace.current;
    telemetry
      ..shareCrashes(on: true)
      ..reportError(StateError('one'), stack)
      ..reportError(StateError('two'), stack)
      ..reportError(ArgumentError('one'), stack);
    await telemetry.idle;

    expect(crashes.sent.map((report) => report.error), [
      isStateError,
      isArgumentError,
    ]);
  });

  test('errors without end stop being reported', () async {
    telemetry.shareCrashes(on: true);
    for (var i = 0; i < 100; i++) {
      telemetry.reportError(
        StateError('x'),
        StackTrace.fromString('#0 main (package:night_inn/a.dart:$i:1)'),
      );
    }
    await telemetry.idle;

    expect(crashes.sent, hasLength(Telemetry.maxCrashReports));
  });
}
