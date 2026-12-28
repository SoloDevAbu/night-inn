import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ni_health/ni_health.dart';

/// Talks to the real Health Connect, which Android 14 has built in. Nobody can
/// grant a permission here, so this proves that every call reaches it and that
/// a missing permission is an answer, not a crash.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Health Connect refuses everything without permission', (
    _,
  ) async {
    final health = NativeSleepHealth();
    final expected = switch (await health.availability()) {
      HealthAvailability.available => HealthProblem.permissionMissing,
      HealthAvailability.needsInstall ||
      HealthAvailability.unsupported => HealthProblem.unavailable,
    };
    final end = DateTime.now().toUtc().subtract(const Duration(hours: 1));
    final start = end.subtract(const Duration(hours: 8));

    expect(await health.grantedPermissions(), switch (expected) {
      HealthProblem.unavailable => isA<HealthGrantsFailed>(),
      _ => isA<HealthGranted>().having(
        (it) => it.permissions,
        'permissions',
        isEmpty,
      ),
    });
    expect(
      await health.writeSleep(
        HealthSleepSession(id: 'emulator-night', start: start, end: end),
      ),
      expected,
    );
    expect(await health.deleteAllSleep(), expected);
    expect(
      await health.readSleep(start, end),
      isA<HealthReadFailed>().having((it) => it.problem, 'problem', expected),
    );
  });
}
