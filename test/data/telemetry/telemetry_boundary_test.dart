import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Whoever used these packages directly would send things past the filters.
void main() {
  test('only lib/data/telemetry uses PostHog and Sentry', () {
    final users = {
      for (final folder in ['lib', 'packages', 'android/app/src'])
        for (final file in Directory(
          folder,
        ).listSync(recursive: true).whereType<File>())
          // Flutter writes this one, to load the plugins.
          if (!file.path.endsWith('GeneratedPluginRegistrant.java') &&
              RegExp(r'\.(dart|kt|java)$').hasMatch(file.path) &&
              RegExp(r'(package:|com\.|io\.)(posthog|sentry)')
                  .hasMatch(file.readAsStringSync()))
            file.path.replaceAll(r'\', '/'),
    };
    expect(users, {
      'lib/data/telemetry/posthog_analytics.dart',
      'lib/data/telemetry/sentry_crash_reports.dart',
    });
  });
}
