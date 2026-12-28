/// An outside service that receives what the user agreed to share: PostHog for
/// events and Sentry for errors.
abstract interface class TelemetryService<T> {
  Future<void> start();

  Future<void> send(T item);

  /// Forgets who the user was, as far as the service had a random id for them.
  Future<void> stop();
}

/// Stands in for a service whose key is missing from this build.
final class MissingTelemetryService<T> implements TelemetryService<T> {
  const new();

  @override
  Future<void> start() async {}

  @override
  Future<void> send(T item) async {}

  @override
  Future<void> stop() async {}
}
