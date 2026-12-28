import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ni_night/ni_night.dart' as native;
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/features/recording/recording.dart';
import 'package:night_inn/features/settings/settings.dart';

import '../../support/app_harness.dart';
import 'support.dart';

final _routes = [
  GoRoute(
    path: '/',
    builder: (_, _) => const SizedBox(),
    routes: [
      settingsRoute([recordingItem]),
      recordingRoute,
    ],
  ),
];

void main() {
  /// Lets files, the database and the plugin answer, then draws the result.
  /// Files answer in real time, and the code after them runs in a pump.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 15; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 4)),
      );
      await tester.pump();
    }
  }

  Future<Phone> open(
    WidgetTester tester, {
    bool isOn = false,
    bool withClips = false,
    Size size = const Size(360, 780),
    double textScale = 1,
  }) async {
    final phone = (await tester.runAsync(() async {
      final phone = await Phone.create(isOn: isOn, routes: _routes);
      if (withClips) {
        await phone.openInn();
        await pumpEventQueue();
        await phone.recording.idle;
        phone
          ..now = DateTime.utc(2026, 12, 28, 19, 12)
          ..hear(
            native.SoundKind.snoring,
            duration: const Duration(minutes: 42),
            clip: const Duration(seconds: 12),
          )
          ..now = DateTime.utc(2026, 12, 28, 22, 5)
          ..hear(native.SoundKind.speech);
        await phone.closeInn();
      }
      return phone;
    }))!;
    await pumpApp(
      tester,
      phone.container,
      location: '/recording',
      size: size,
      textScale: textScale,
    );
    await settle(tester);
    return phone;
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
    await settle(tester);
  }

  testWidgets('asks for consent before it asks for the microphone', (
    tester,
  ) async {
    final phone = await open(tester);
    expect(find.text('Off'), findsOneWidget);
    await tap(tester, find.text('Listen at night'));
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/consent.png'),
    );
    await tap(tester, find.text('Not now'));
    expect(phone.recorder.permission, native.MicrophonePermission.denied);
    expect(phone.container.read(recordingEnabledProvider), isFalse);

    await tap(tester, find.text('Listen at night'));
    await tap(tester, find.text('Turn on'));
    expect(phone.container.read(recordingEnabledProvider), isTrue);
    expect(find.text('Starts when you open the inn'), findsOneWidget);

    await tap(tester, find.text('Listen at night'));
    expect(phone.container.read(recordingEnabledProvider), isFalse);
  });

  testWidgets('stays off after a no', (tester) async {
    final phone = await open(tester);
    phone.recorder.answer = native.MicrophonePermission.denied;
    await tap(tester, find.text('Listen at night'));
    await tap(tester, find.text('Turn on'));
    expect(find.textContaining('Without the microphone'), findsOneWidget);
    expect(phone.container.read(recordingEnabledProvider), isFalse);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('leads to the settings after a final no', (tester) async {
    final phone = await open(tester);
    phone.recorder.permission = native.MicrophonePermission.deniedForever;
    await tap(tester, find.text('Listen at night'));
    await tap(tester, find.text('Turn on'));
    await tap(tester, find.text('Open settings'));
    expect(phone.recorder.settingsOpened, isTrue);
  });

  testWidgets('offers the microphone when the permission is gone', (
    tester,
  ) async {
    final phone = await open(tester, isOn: true);
    phone.recorder.permission = native.MicrophonePermission.denied;
    unawaited(phone.recording.startAgain());
    await settle(tester);
    await tap(tester, find.text('Allow the microphone'));
    expect(phone.status, RecordingStatus.ready);
  });

  testWidgets('does not listen without its notice', (tester) async {
    final phone = await open(tester, isOn: true);
    phone.recorder
      ..noticeAllowed = false
      ..noticeAnswer = false;
    unawaited(phone.recording.startAgain());
    await settle(tester);
    expect(phone.status, RecordingStatus.needsNotice);
    await tap(tester, find.text('Allow the notice'));
    await tap(tester, find.text('Open settings'));
    expect(phone.recorder.settingsOpened, isTrue);

    phone.recorder.noticeAnswer = true;
    await tap(tester, find.text('Allow the notice'));
    expect(phone.status, RecordingStatus.ready);
  });

  testWidgets('shows the clips of a night', (tester) async {
    await open(tester, isOn: true, withClips: true);
    // 19:12 UTC is after midnight in India, but still Monday's night.
    expect(find.text('Mon 28 Dec'), findsOneWidget);
    expect(find.text('Snored for 42 min. Talked once.'), findsOneWidget);
    expect(find.text('12:42 AM, 12 s'), findsOneWidget);
    await expectLater(
      find.byType(WidgetsApp),
      matchesGoldenFile('goldens/clips.png'),
    );
  });

  testWidgets('fits a small phone with text at twice the size', (tester) async {
    await open(
      tester,
      isOn: true,
      withClips: true,
      size: const Size(320, 480),
      textScale: 2,
    );
    await tester.scrollUntilVisible(
      find.text('Delete all recordings'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await settle(tester);
    expect(tester.takeException(), isNull);
  });

  testWidgets('plays and stops a clip', (tester) async {
    final phone = await open(tester, isOn: true, withClips: true);
    const name = 'Snoring at 12:42 AM';
    await tap(tester, find.bySemanticsLabel('Play $name'));
    expect(find.bySemanticsLabel('Stop $name'), findsOneWidget);
    phone.recorder.finishClip();
    await settle(tester);
    await tap(tester, find.bySemanticsLabel('Play $name'));
    await tap(tester, find.bySemanticsLabel('Play Sleep talk at 3:35 AM'));
    expect(find.bySemanticsLabel('Play $name'), findsOneWidget);
    await tap(tester, find.bySemanticsLabel('Stop Sleep talk at 3:35 AM'));
    expect(find.bySemanticsLabel(RegExp('^Stop ')), findsNothing);
  });

  testWidgets('leaving the screen stops the clip', (tester) async {
    final phone = await open(tester, isOn: true, withClips: true);
    await tap(tester, find.bySemanticsLabel('Play Snoring at 12:42 AM'));
    expect(phone.recorder.playingId, isNotNull);
    await tap(tester, find.bySemanticsLabel('Back'));
    await tester.pumpAndSettle();
    expect(phone.recorder.playingId, isNull);
  });

  testWidgets('deletes a clip after asking', (tester) async {
    final phone = await open(tester, isOn: true, withClips: true);
    final button = find.bySemanticsLabel('Delete Snoring at 12:42 AM');
    await tap(tester, button);
    await tap(tester, find.text('Cancel'));
    expect(button, findsOneWidget);
    await tap(tester, button);
    await tap(tester, find.text('Delete'));
    expect(button, findsNothing);
    expect(phone.clipFolder.listSync(), hasLength(1));
  });

  testWidgets('deletes all recordings after asking', (tester) async {
    final phone = await open(tester, isOn: true, withClips: true);
    await tap(tester, find.text('Delete all recordings'));
    await tap(tester, find.text('Delete all'));
    expect(find.text('All recordings are deleted.'), findsOneWidget);
    expect(find.text('No clips yet. Snore away!'), findsOneWidget);
    expect(phone.clipFolder.listSync(), isEmpty);
    expect(
      await tester.runAsync(
        phone.container.read(recordingRepositoryProvider).loadAll,
      ),
      isEmpty,
    );
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('the settings lead here', (tester) async {
    final phone = await open(tester, isOn: true);
    await pumpApp(tester, phone.container, location: '/settings');
    await settle(tester);
    await tap(tester, find.text('Night recording'));
    expect(find.byType(RecordingScreen), findsOneWidget);
  });
}
