import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Recordings must never leave the phone through a backup or a phone transfer.
void main() {
  test('Android backup and device transfer copy nothing', () {
    const main = 'android/app/src/main';
    final manifest = File('$main/AndroidManifest.xml').readAsStringSync();
    expect(manifest, contains('android:allowBackup="false"'));
    expect(
      manifest,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );

    final rules = File('$main/res/xml/data_extraction_rules.xml')
        .readAsStringSync();
    expect(rules, isNot(contains('<include')));
    for (final section in ['cloud-backup', 'device-transfer']) {
      final body = rules.split('<$section>')[1].split('</$section>')[0];
      for (final domain in [
        'root',
        'file',
        'database',
        'sharedpref',
        'external',
        'device_root',
        'device_file',
        'device_database',
        'device_sharedpref',
      ]) {
        expect(
          body,
          contains('<exclude domain="$domain" path="." />'),
          reason: '$section must exclude $domain',
        );
      }
    }
  });

  test('PostHog waits until the app has set up its filter', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    expect(
      manifest,
      matches(
        RegExp(
          r'PostHogFlutterInitializer"\s+tools:node="remove"[\s\S]*'
          r'com\.posthog\.posthog\.AUTO_INIT"\s+android:value="false"',
        ),
      ),
    );
  });
}
