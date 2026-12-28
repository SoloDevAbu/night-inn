import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/error_hooks.dart';
import 'package:night_inn/data/telemetry/posthog_analytics.dart';
import 'package:night_inn/data/telemetry/sentry_crash_reports.dart';
import 'package:night_inn/data/telemetry/telemetry.dart';
import 'package:night_inn/data/telemetry/telemetry_service.dart';

/// Both are off until the user says yes.
final NotifierProvider<SettingNotifier<bool>, bool> shareUsageProvider =
    settingProvider('telemetry.usage', false);

final NotifierProvider<SettingNotifier<bool>, bool> shareCrashesProvider =
    settingProvider('telemetry.crashes', false);

// Public client keys, given to the build with --dart-define.
const _postHogKey = String.fromEnvironment('POSTHOG_KEY');
const _postHogHost = String.fromEnvironment(
  'POSTHOG_HOST',
  defaultValue: 'https://eu.i.posthog.com',
);
const _sentryDsn = String.fromEnvironment('SENTRY_DSN');

final analyticsServiceProvider = Provider<TelemetryService<AnalyticsEvent>>(
  (_) => _postHogKey.isEmpty
      ? const MissingTelemetryService()
      : const PostHogAnalytics(projectToken: _postHogKey, host: _postHogHost),
);

final crashServiceProvider = Provider<TelemetryService<CrashReport>>(
  (_) => _sentryDsn.isEmpty
      ? const MissingTelemetryService()
      : const SentryCrashReports(dsn: _sentryDsn),
);

/// Follows the user's two choices from startup on. A feature uses it like this:
///
/// ```dart
/// ref.read(telemetryProvider).track(AnalyticsEvent.guestArrived(rarity));
/// ```
final telemetryProvider = Provider<Telemetry>((ref) {
  final telemetry = Telemetry(
    analytics: ref.watch(analyticsServiceProvider),
    crashes: ref.watch(crashServiceProvider),
  );
  final hooks = ErrorHooks(telemetry);
  ref
    ..onDispose(hooks.remove)
    ..listen(shareCrashesProvider, fireImmediately: true, (_, on) {
      telemetry.shareCrashes(on: on);
      on ? hooks.install() : hooks.remove();
    })
    ..listen(
      shareUsageProvider,
      fireImmediately: true,
      (_, on) => telemetry.shareUsage(on: on),
    );
  return telemetry..track(const AnalyticsEvent.appOpened());
});
