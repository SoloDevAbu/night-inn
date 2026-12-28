/// An outside service that receives what the user agreed to share: PostHog for
/// events and Sentry for errors.
abstract interface class TelemetryService<T> {
  Future<void> start();

  Future<void> send(T item);

  /// Sends nothing more, and forgets the random id if the service had one.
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
