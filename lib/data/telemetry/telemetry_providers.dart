import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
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

/// Empty until the user shares usage, and again once they stop.
final NotifierProvider<SettingNotifier<String>, String> sharingIdProvider =
    settingProvider('telemetry.id', '');

final class _SavedSharingId implements SharingId {
  const new(this._ref);

  final Ref _ref;

  @override
  Future<String> load() async {
    final saved = _ref.read(sharingIdProvider);
    if (saved.isNotEmpty) return saved;
    final id = _ref.read(newIdProvider)();
    await _ref.read(sharingIdProvider.notifier).set(id);
    return id;
  }

  @override
  Future<void> forget() => _ref.read(sharingIdProvider.notifier).set('');
}

final savedSharingIdProvider = Provider<SharingId>(_SavedSharingId.new);

final analyticsServiceProvider = Provider<TelemetryService<AnalyticsEvent>>(
  (ref) => _postHogKey.isEmpty
      ? const MissingTelemetryService()
      : PostHogAnalytics(
          projectToken: _postHogKey,
          host: _postHogHost,
          ids: ref.watch(savedSharingIdProvider),
        ),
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
      if (on) hooks.install();
    })
    ..listen(
      shareUsageProvider,
      fireImmediately: true,
      (_, on) => telemetry.shareUsage(on: on),
    );
  if (!ref.read(shareUsageProvider) && ref.read(sharingIdProvider).isNotEmpty) {
    // The app was killed between saving the no and forgetting the id.
    unawaited(ref.read(savedSharingIdProvider).forget());
  }
  return telemetry..track(const AnalyticsEvent.appOpened());
});
