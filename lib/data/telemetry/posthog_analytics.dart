import 'package:flutter/foundation.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/telemetry_service.dart';
import 'package:posthog_flutter/posthog_flutter.dart';

final class PostHogAnalytics implements TelemetryService<AnalyticsEvent> {
  const new({required this.projectToken, required this.host});

  final String projectToken;
  final String host;

  @override
  Future<void> start() => Posthog().setup(
    PostHogConfig(projectToken, beforeSend: [keepOnlyAllowed])
      ..host = host
      ..personProfiles = PostHogPersonProfiles.never
      ..disableGeoIp = true
      // All of these send events or requests of their own, and most of them
      // skip the filter above.
      ..captureApplicationLifecycleEvents = false
      ..preloadFeatureFlags = false
      ..sendFeatureFlagEvent = false
      ..sessionReplay = false
      ..surveys = false
      ..capturePushNotificationSubscriptions = false
      ..capturePushNotificationOpened = false,
  );

  @override
  Future<void> send(AnalyticsEvent event) =>
      Posthog().capture(eventName: event.name, properties: event.fields);

  @override
  Future<void> stop() async {
    // A new random id, so that sharing again later starts from nothing.
    await Posthog().reset();
    await Posthog().close();
  }

  /// What PostHog adds by itself and may keep. It also adds the phone's model,
  /// language, time zone, network and more, which nobody here needs.
  static const _systemProperties = {
    r'$app_version',
    r'$app_build',
    r'$os_name',
    r'$os_version',
    r'$lib',
    r'$lib_version',
  };

  /// Rebuilds [event] from what is allowed. Null drops an event that is not on
  /// the list or has a field or value that is not.
  @visibleForTesting
  static PostHogEvent? keepOnlyAllowed(PostHogEvent event) {
    final allowed = allowedAnalyticsFields[event.event];
    if (allowed == null) return null;

    final kept = <String, Object>{
      // PostHog fills in the sender's address unless there already is one.
      r'$ip': '0.0.0.0',
    };
    for (final MapEntry(:key, :value) in (event.properties ?? {}).entries) {
      if (allowed[key] case final values?) {
        if (!values.contains(value)) return null;
        kept[key] = value;
      } else if (_systemProperties.contains(key)) {
        kept[key] = value;
      } else if (!key.startsWith(r'$')) {
        return null;
      }
    }
    return PostHogEvent(
      event: event.event,
      properties: kept,
      options: {'process_person_profile': false},
      uuid: event.uuid,
      distinctId: event.distinctId,
      timestamp: event.timestamp,
    );
  }
}
