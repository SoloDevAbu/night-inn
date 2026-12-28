import 'package:flutter/foundation.dart';
import 'package:night_inn/data/telemetry/telemetry.dart';
import 'package:night_inn/data/telemetry/telemetry_service.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

/// Uses only the Dart part of Sentry. Its Android part reports crashes in
/// Kotlin by itself, with their messages, and skips the filter below.
final class SentryCrashReports implements TelemetryService<CrashReport> {
  const new({required this.dsn});

  final String dsn;

  @override
  Future<void> start() async {
    final info = await PackageInfo.fromPlatform();
    await Sentry.init((options) {
      options
        ..dsn = dsn
        ..debug = false
        ..release = '${info.packageName}@${info.version}+${info.buildNumber}'
        ..environment = kReleaseMode ? 'production' : 'development'
        ..sendDefaultPii = false
        ..sendClientReports = false
        ..maxBreadcrumbs = 0
        ..beforeSend = keepOnlyAllowed
        ..beforeSendFeedback = (_, _) => null;
      // They look for errors, logs and facts about the phone on their own. The
      // app hands over its errors itself.
      options.integrations.toList().forEach(options.removeIntegration);
    });
  }

  @override
  Future<void> send(CrashReport report) =>
      Sentry.captureException(report.error, stackTrace: report.stack);

  @override
  Future<void> stop() => Sentry.close();

  /// Rebuilds [event] with only the types of the errors and where in the code
  /// they happened. The message of an error can hold anything, such as a file
  /// name, a row from the database or what somebody said in their sleep.
  @visibleForTesting
  static SentryEvent? keepOnlyAllowed(SentryEvent event, Hint hint) {
    final exceptions = event.exceptions;
    if (exceptions == null || exceptions.isEmpty) return null;
    hint
      ..attachments.clear()
      ..screenshot = null
      ..viewHierarchy = null;
    return SentryEvent(
      eventId: event.eventId,
      timestamp: event.timestamp,
      platform: event.platform,
      level: event.level,
      release: event.release,
      environment: event.environment,
      sdk: event.sdk,
      exceptions: [
        for (final exception in exceptions)
          SentryException(
            type: exception.type,
            value: null,
            stackTrace: SentryStackTrace(
              frames: [
                ...?exception.stackTrace?.frames.map(_cleanFrame).nonNulls,
              ],
            ),
          ),
      ],
    );
  }

  /// Null unless the frame points to code. A line that Sentry could not read
  /// ends up as the name of a function.
  static SentryStackFrame? _cleanFrame(SentryStackFrame frame) {
    final path = frame.absPath;
    if (path == null || !path.startsWith(RegExp('package:|dart:'))) return null;
    return SentryStackFrame(
      absPath: path,
      fileName: frame.fileName,
      function: frame.function,
      package: frame.package,
      lineNo: frame.lineNo,
      colNo: frame.colNo,
      inApp: frame.inApp,
      platform: frame.platform,
    );
  }
}
