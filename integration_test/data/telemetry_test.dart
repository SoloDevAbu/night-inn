import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/posthog_analytics.dart';
import 'package:posthog_flutter/posthog_flutter.dart';

final class _CountingId implements SharingId {
  int _count = 1;

  @override
  Future<String> load() async => 'ours-$_count';

  @override
  Future<void> forget() async => _count++;
}

/// The real Android side of PostHog against a server on the phone itself, to
/// see everything that leaves. The debug build may talk to 127.0.0.1 only.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('PostHog sends only our events, under only our ids', (_) async {
    final requests = <(String path, String body)>[];
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0)
      ..listen((request) async {
        final bytes = await request.expand((chunk) => chunk).toList();
        final zipped = bytes.length > 1 && bytes[0] == 0x1f && bytes[1] == 0x8b;
        requests.add((
          request.uri.path,
          utf8.decode(zipped ? gzip.decode(bytes) : bytes),
        ));
        request.response.headers.contentType = ContentType.json;
        // A project with flags, which tempts PostHog to ask for them.
        request.response.write('{"hasFeatureFlags": true, "status": 1}');
        await request.response.close();
      });
    addTearDown(() => server.close(force: true));

    Future<void> waitFor(String text) async {
      final deadline = DateTime.now().add(const Duration(seconds: 60));
      while (!requests.any((request) => request.$2.contains(text))) {
        if (DateTime.now().isAfter(deadline)) {
          fail('$text never arrived, only ${requests.map((r) => r.$1)}');
        }
        await Future<void>.delayed(const Duration(milliseconds: 200));
      }
    }

    final service = PostHogAnalytics(
      projectToken: 'phc_test',
      host: 'http://127.0.0.1:${server.port}',
      ids: _CountingId(),
    );
    final idsOfPostHog = <String>{};
    for (final id in ['ours-1', 'ours-2']) {
      await service.start();
      idsOfPostHog.add(await Posthog().getDistinctId());
      await service.send(const AnalyticsEvent.appOpened());
      await Posthog().flush();
      await waitFor(id);
      await service.stop();
    }
    // Time for a request that stopping might cause.
    await Future<void>.delayed(const Duration(seconds: 5));

    for (final (path, body) in requests) {
      expect(path, anyOf('/i/v1/analytics/events', '/array/phc_test/config'));
      for (final id in idsOfPostHog) {
        expect(id, isNotEmpty);
        expect(body, isNot(contains(id)), reason: path);
      }
      expect(body, isNot(contains('timezone')), reason: path);
      expect(body, isNot(contains(r'$device_model')), reason: path);
    }
  });
}
