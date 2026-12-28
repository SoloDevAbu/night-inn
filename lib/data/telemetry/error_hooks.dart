import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:night_inn/data/telemetry/telemetry.dart';

/// Hands every error that nobody caught to [Telemetry], next to what already
/// happens with it. [Telemetry] ignores them while the user shares nothing.
final class ErrorHooks {
  new(this._telemetry);

  final Telemetry _telemetry;
  bool _installed = false;
  FlutterExceptionHandler? _flutterBefore;
  ErrorCallback? _platformBefore;

  /// Works once. After [remove], a handler on top may still call these, and
  /// saving that one as the handler before would make the two call each other
  /// forever.
  void install() {
    if (_installed) return;
    _installed = true;
    _flutterBefore = FlutterError.onError;
    _platformBefore = PlatformDispatcher.instance.onError;
    FlutterError.onError = _onFlutterError;
    PlatformDispatcher.instance.onError = _onPlatformError;
  }

  void remove() {
    if (FlutterError.onError == _onFlutterError) {
      FlutterError.onError = _flutterBefore;
    }
    if (PlatformDispatcher.instance.onError == _onPlatformError) {
      PlatformDispatcher.instance.onError = _platformBefore;
    }
  }

  void _onFlutterError(FlutterErrorDetails details) {
    if (!details.silent) {
      _telemetry.reportError(details.exception, details.stack);
    }
    _flutterBefore?.call(details);
  }

  bool _onPlatformError(Object error, StackTrace stack) {
    _telemetry.reportError(error, stack);
    // False keeps the usual message in the phone's log.
    return _platformBefore?.call(error, stack) ?? false;
  }
}
