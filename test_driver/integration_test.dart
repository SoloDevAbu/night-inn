import 'package:integration_test/integration_test_driver.dart';

/// Waits on the computer for the result of a test that runs in the app.
/// See tool/app_device_tests.sh.
Future<void> main() => integrationDriver(
  timeout: const Duration(minutes: 5),
  responseDataCallback: null,
);
