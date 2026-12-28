import 'package:night_inn/data/telemetry/telemetry_service.dart';

/// Writes down what an outside service would have been asked to do.
final class FakeTelemetryService<T> implements TelemetryService<T> {
  /// `start`, `stop` and every item, in order.
  final log = <Object?>[];

  /// Runs before each step, to make it slow or fail.
  Future<void> Function() onStep = () async {};

  List<T> get sent =>
      log.whereType<T>().where((item) => item is! String).toList();

  @override
  Future<void> start() => _step('start');

  @override
  Future<void> send(T item) => _step(item);

  @override
  Future<void> stop() => _step('stop');

  Future<void> _step(Object? entry) async {
    await onStep();
    log.add(entry);
  }
}
