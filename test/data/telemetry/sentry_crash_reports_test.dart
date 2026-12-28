import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/telemetry/sentry_crash_reports.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:sentry_flutter/sentry_flutter.dart';

const _secret = 'the ducks are in the kitchen';

final class _ClipError implements Exception {
  const new(this.transcript);

  final String transcript;

  @override
  String toString() => 'Could not save "$transcript" to /data/clips/7.wav';
}

/// Sends real reports to a server on this computer, to see what truly leaves.
void main() {
  late HttpServer server;
  late List<String> received;
  late SentryCrashReports service;

  setUp(() async {
    PackageInfo.setMockInitialValues(
      appName: 'Night Inn',
      packageName: 'com.solodevabu.nightinn',
      version: '0.1.0',
      buildNumber: '1',
      buildSignature: '',
    );
    received = [];
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0)
      ..listen((request) async {
        final bytes = await request.expand((chunk) => chunk).toList();
        final zipped = request.headers.value('content-encoding') == 'gzip';
        received.add(utf8.decode(zipped ? gzip.decode(bytes) : bytes));
        request.response.write('{}');
        await request.response.close();
      });
    service = SentryCrashReports(
      dsn: 'http://key@${server.address.address}:${server.port}/1',
    );
    await service.start();
    addTearDown(() async {
      await service.stop();
      await server.close(force: true);
    });
  });

  test('a report says what broke and where, but not the message', () async {
    try {
      throw const _ClipError(_secret);
    } on _ClipError catch (error, stack) {
      await service.send((error: error, stack: stack));
    }

    final report = received.single;
    expect(report, isNot(contains(_secret)));
    expect(report, isNot(contains('7.wav')));
    // Tests run from a file, and a path can hold the name of its owner.
    expect(report, isNot(contains(Directory.current.path)));
    expect(report, isNot(contains(Platform.localHostname)));

    final event =
        jsonDecode(report.trim().split('\n').last) as Map<String, Object?>;
    expect(event.keys.toSet(), {
      'event_id',
      'timestamp',
      'platform',
      'release',
      'environment',
      'sdk',
      'exception',
    });
    expect(event['release'], 'com.solodevabu.nightinn@0.1.0+1');
    final values =
        (event['exception']! as Map<String, Object?>)['values']!
            as List<Object?>;
    final exception = values.single! as Map<String, Object?>;
    expect(exception['type'], '_ClipError');
    expect(exception, isNot(contains('value')));
  });

  test('frames keep their place in the code', () async {
    await service.send((
      error: StateError(_secret),
      stack: StackTrace.fromString('''
#0      ClipStore.save (package:night_inn/data/clips.dart:12:5)
#1      $_secret
#2      main (file:///home/dana/clips.dart:3:1)
#3      Timer._run (dart:async/timer.dart:18:1)
'''),
    ));

    final report = received.single;
    expect(report, contains('package:night_inn/data/clips.dart'));
    expect(report, contains('ClipStore.save'));
    expect(report, contains('"lineno":12'));
    expect(report, contains('dart:async'));
    expect(report, isNot(contains(_secret)));
    expect(report, isNot(contains('dana')));
  });

  test('refuses everything that is not an error', () async {
    await Sentry.captureMessage(_secret);
    await Sentry.captureFeedback(SentryFeedback(message: _secret));
    expect(received, isEmpty);
  });

  test('drops what others attach to an error', () async {
    await Sentry.addBreadcrumb(Breadcrumb(message: _secret));
    await Sentry.captureException(
      StateError('x'),
      stackTrace: StackTrace.current,
      hint: Hint.withAttachment(
        SentryAttachment.fromIntList(utf8.encode(_secret), 'clip.wav'),
      ),
      withScope: (scope) async {
        await scope.setUser(SentryUser(id: _secret));
        await scope.setTag('app', _secret);
        await scope.setContexts('night', _secret);
      },
    );

    expect(received.single, isNot(contains(_secret)));
    expect(received.single, isNot(contains('clip.wav')));
  });

  test('sends nothing after it was stopped', () async {
    await service.stop();
    await service.send((error: StateError('x'), stack: StackTrace.current));
    expect(received, isEmpty);
  });
}
