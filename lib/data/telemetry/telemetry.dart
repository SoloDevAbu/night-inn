import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/telemetry_service.dart';

typedef CrashReport = ({Object error, StackTrace stack});

/// The only way for the app to tell anyone outside the phone what happened.
///
/// Nothing leaves unless the user switched that kind of sharing on. A failure
/// in here never reaches the caller, because the app works just as well
/// without it.
final class Telemetry {
  new({
    required TelemetryService<AnalyticsEvent> analytics,
    required TelemetryService<CrashReport> crashes,
  }) : _analytics = _Channel(analytics),
       _crashes = _Channel(crashes);

  /// An error in a widget can come back on every frame.
  static const maxCrashReports = 20;

  final _Channel<AnalyticsEvent> _analytics;
  final _Channel<CrashReport> _crashes;
  final _reported = <String>{};

  void shareUsage({required bool on}) => _analytics.turn(on: on);

  void shareCrashes({required bool on}) => _crashes.turn(on: on);

  void track(AnalyticsEvent event) => _analytics.send(event);

  /// Reports each error once per run of the app. What it says is not sent, only
  /// its type and where in the code it happened.
  void reportError(Object error, StackTrace? stack) {
    if (!_crashes.isOn || _reported.length >= maxCrashReports) return;
    final trace = stack ?? StackTrace.empty;
    if (_reported.add('${error.runtimeType}\n$trace')) {
      _crashes.send((error: error, stack: trace));
    }
  }

  /// Completes when everything asked for so far is done.
  @visibleForTesting
  Future<void> get idle => (_analytics._last, _crashes._last).wait;
}

/// Hands work to a service one piece at a time, so that starting it, sending
/// and stopping it never overtake each other.
final class _Channel<T> {
  new(this._service);

  static const _patience = Duration(seconds: 15);

  final TelemetryService<T> _service;
  Future<void> _last = Future.value();
  bool isOn = false;

  void turn({required bool on}) {
    if (on == isOn) return;
    isOn = on;
    _enqueue(on ? _service.start : _service.stop);
  }

  void send(T item) {
    if (!isOn) return;
    _enqueue(() async {
      // The user may have switched it off while this was waiting.
      if (isOn) await _service.send(item);
    });
  }

  void _enqueue(Future<void> Function() work) {
    _last = _last.then((_) async {
      try {
        await work().timeout(_patience);
      } on Object catch (error) {
        // Reporting it would only fail again. The message could be private.
        debugPrint('Telemetry failed: ${error.runtimeType}');
      }
    });
  }
}
