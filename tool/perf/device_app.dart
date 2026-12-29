// Its output is the result, and tool/perf/run.sh reads it from the log.
// ignore_for_file: avoid_print
import 'dart:async';
import 'dart:convert';
import 'dart:developer';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'package:flame/game.dart' show GameWidget;
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ni_media/ni_media.dart';
import 'package:ni_speech/ni_speech.dart';
import 'package:night_inn/app/night_inn_app.dart';
import 'package:night_inn/app/registry.dart';
import 'package:night_inn/app/start.dart';
import 'package:night_inn/data/app_folders.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/domain/time/wall_time.dart';
import 'package:night_inn/features/blocking/blocking.dart';
import 'package:night_inn/features/guests/guests.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/home_widget/home_widget.dart';
import 'package:night_inn/features/inn/inn.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/recording/recording.dart';
import 'package:night_inn/features/share/reveal.dart';
import 'package:night_inn/features/share/reveal_maker.dart';
import 'package:night_inn/features/share/reveal_providers.dart';
import 'package:night_inn/features/sleep/sleep.dart';
import 'package:night_inn/game/inn/inn_game.dart';
import 'package:night_inn/game/inn/inn_view.dart';

/// The real app, which does by itself what tool/perf/run.sh asks for and prints
/// lines such as `PERF {"scene": "home", ...}`. README.md says more.
Future<void> main() async {
  final watch = Stopwatch()..start();
  final job = Process.runSync('getprop', [
    'debug.night_inn.perf',
  ]).stdout.toString().trim();
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await switch (job) {
      'seed' => _seed(),
      'start' => _start(watch),
      'frames' => _frames(),
      'memory' => _memory(),
      'night' => _night(),
      _ => throw StateError('No job is called "$job"'),
    };
    print('PERF done $job');
  } on Object catch (error, stack) {
    print('PERF failed $job: $error\n$stack');
  }
}

void _report(Map<String, Object?> line) => print('PERF ${jsonEncode(line)}');

Future<void> _wait(int milliseconds) =>
    Future<void>.delayed(Duration(milliseconds: milliseconds));

/// An evening with the busiest scene: it is dark, a festival is on, every area
/// is open, and the house is full.
final DateTime _evening = DateTime(2026, 12, 29, 22);

Future<ProviderContainer> _open({bool isEvening = false}) async {
  final (folders, settings) = await (
    AppFolders.find(),
    SettingsStore.open(),
  ).wait;
  final running = Stopwatch()..start();
  final container = createAppContainer([
    appFoldersProvider.overrideWithValue(folders),
    settingsStoreProvider.overrideWithValue(settings),
    if (isEvening)
      clockProvider.overrideWithValue(
        () => _evening.add(running.elapsed).toUtc(),
      ),
  ]);
  runApp(
    UncontrolledProviderScope(container: container, child: const NightInnApp()),
  );
  return container;
}

Future<void> _until(bool Function() isTrue, String what) async {
  for (var i = 0; i < 1200; i++) {
    if (isTrue()) return;
    await _wait(50);
  }
  throw StateError('Waited too long for $what');
}

bool _isShown(Finder finder) =>
    // Null until runApp has done its work.
    WidgetsBinding.instance.rootElement != null && finder.evaluate().isNotEmpty;

/// Makes the inn of someone who has played for months.
Future<void> _seed() async {
  await (await SettingsStore.open()).write('onboarding.done', true);
  final container = await _open();
  final inns = container.read(innRepositoryProvider);
  await _until(() => container.read(innProvider).value != null, 'the inn');
  await inns.change(
    (inn) => Inn(
      id: inn.id,
      name: inn.name,
      seed: inn.seed,
      areas: [
        for (final area in AreaId.values) Area(area, level: Area.maxLevel),
      ],
    ),
  );

  final catalog = await container.read(guestCatalogProvider.future);
  final today = container.read(timeZoneProvider).dateAt(DateTime.now().toUtc());
  await container.read(guestBookRepositoryProvider).change((book) {
    var full = book;
    for (final (index, profile) in catalog.profiles.indexed) {
      full = full.welcome(profile.guest.id, today.addDays(-1 - index));
    }
    return full;
  });

  final decorations = container.read(decorationRepositoryProvider);
  const sprites = ['mushroom_stool', 'jack_o_lantern', 'potted_fern'];
  for (final area in AreaId.values) {
    for (var x = 0; x < 8; x++) {
      await decorations.save(
        OwnedDecoration(
          id: 'perf-${area.name}-$x',
          decorationId: sprites[x % sprites.length],
          placement: Placement(area: area, x: x, y: 4),
        ),
      );
    }
  }
  // Let the widget and the backup see all of that.
  await _wait(5000);
}

/// Whether the inn itself is on the screen, and not only the place for it.
bool _isInnDrawn() {
  if (!_isShown(find.byType(InnView))) return false;
  final widget =
      find.byType(GameWidget<InnGame>).evaluate().firstOrNull?.widget
          as GameWidget<InnGame>?;
  final world = widget?.game?.world;
  return world != null &&
      world.isMounted &&
      world.children.any((layer) => layer.isMounted);
}

/// How long the app takes from its first line of Dart. run.sh works out the
/// time since the tap from `innDrawnAt`, which is a time of day.
Future<void> _start(Stopwatch watch) async {
  final container = await _open();
  final shown = <String, int>{};
  // What the inn waits for.
  for (final (name, provider) in [
    ('artMs', innSpritesProvider),
    ('innDataMs', innProvider),
    ('decorationsMs', innDecorationsProvider),
    ('guestBookMs', innGuestBookProvider),
  ]) {
    container.listen(provider as ProviderListenable<AsyncValue<Object?>>, (
      _,
      now,
    ) {
      if (now.value != null) shown[name] ??= watch.elapsedMilliseconds;
    });
  }
  // The number of the first frame with the inn in it.
  final done = Completer<int>();
  void look(Duration _) {
    shown['firstFrameMs'] ??= watch.elapsedMilliseconds;
    if (_isShown(find.byType(InnView))) {
      shown['innMs'] ??= watch.elapsedMilliseconds;
    }
    if (_isInnDrawn()) {
      shown['innDrawnMs'] = watch.elapsedMilliseconds;
      done.complete(PlatformDispatcher.instance.frameData.frameNumber);
      return;
    }
    // The title moves, so there will be other frames.
    SchedulerBinding.instance.addPostFrameCallback(look);
  }

  final timings = <FrameTiming>[];
  SchedulerBinding.instance
    ..addPostFrameCallback(look)
    ..addTimingsCallback(timings.addAll);
  final frame = await done.future.timeout(const Duration(seconds: 60));
  final before = watch.elapsedMilliseconds;
  while (container.read(homeWidgetKeeperProvider) == null &&
      watch.elapsedMilliseconds - before < 30000) {
    await _wait(20);
  }
  shown['widgetSentMs'] = watch.elapsedMilliseconds;
  await _wait(2000);
  final drawn = timings.firstWhere((it) => it.frameNumber == frame);
  _report({
    'scene': 'start',
    ...shown,
    'innDrawnAt':
        drawn.timestampInMicroseconds(FramePhase.rasterFinishWallTime) ~/ 1000,
    'slowestBuildMs': _ms(timings.map((it) => it.buildDuration)).last,
  });
}

List<double> _ms(Iterable<Duration> times) =>
    [for (final time in times) time.inMicroseconds / 1000]..sort();

/// Collects the frames while [action] runs.
Future<void> _measure(String scene, Future<void> Function() action) async {
  // What is still moving from before.
  await _wait(1000);
  final timings = <FrameTiming>[];
  final binding = SchedulerBinding.instance..addTimingsCallback(timings.addAll);
  final from = Timeline.now;
  await action();
  final to = Timeline.now;
  // The engine reports frames in groups.
  await _wait(1500);
  binding.removeTimingsCallback(timings.addAll);

  final frames = [
    for (final timing in timings)
      if (timing.timestampInMicroseconds(FramePhase.buildStart) case final at
          when at >= from && at <= to)
        timing,
  ];
  final builds = _ms(frames.map((it) => it.buildDuration));
  final rasters = _ms(frames.map((it) => it.rasterDuration));
  double at(List<double> sorted, double part) =>
      sorted.isEmpty ? 0 : sorted[((sorted.length - 1) * part).round()];
  _report({
    'scene': scene,
    'frames': frames.length,
    'framesPerSecond': double.parse(
      (frames.length * 1000000 / (to - from)).toStringAsFixed(1),
    ),
    for (final (name, sorted) in [('build', builds), ('raster', rasters)]) ...{
      '${name}Ms50': at(sorted, 0.5),
      '${name}Ms90': at(sorted, 0.9),
      '${name}Ms99': at(sorted, 0.99),
      '${name}MsMax': at(sorted, 1),
    },
  });
}

Future<void> _frames() async {
  final container = await _open(isEvening: true);
  await _until(() => _isShown(find.byType(InnView)), 'the inn');
  await _measure('home, just opened', () => _wait(4000));
  await _until(
    () => container.read(homeWidgetKeeperProvider) != null,
    'the pictures of the widget',
  );
  final phone = LiveWidgetController(WidgetsBinding.instance);
  final router = container.read(routerProvider);
  final inn = find.byType(InnView);

  await _measure('home', () => _wait(8000));
  await _measure('home, dragged', () async {
    for (var i = 0; i < 4; i++) {
      await phone.timedDrag(
        inn,
        Offset(i.isEven ? -250 : 250, i.isEven ? 60 : -60),
        const Duration(milliseconds: 900),
      );
    }
  });
  for (final path in ['/settings', '/guests', '/build']) {
    await _measure('doors of $path', () async {
      for (var i = 0; i < 4; i++) {
        unawaited(router.push(path));
        await _wait(700);
        router.pop();
        await _wait(700);
      }
    });
  }
  unawaited(router.push('/guests'));
  await _wait(1000);
  await _measure('guest book, scrolled', () async {
    for (var i = 0; i < 6; i++) {
      await phone.fling(
        find.byType(Scrollable).hitTestable().first,
        Offset(0, i < 3 ? -400 : 400),
        2500,
      );
      await _wait(700);
    }
  });
  router.pop();
  unawaited(router.push('/settings'));
  await _wait(1000);
  await _measure('settings, untouched', () => _wait(5000));
}

/// Opens every screen again and again. run.sh reads the memory after each
/// round, so a screen that is never freed shows up as growth.
Future<void> _memory() async {
  final container = await _open(isEvening: true);
  await _until(() => _isShown(find.byType(InnView)), 'the inn');
  await _wait(5000);
  final router = container.read(routerProvider);
  await _pauseFor('home');
  for (var round = 1; round <= 3; round++) {
    for (final action in homeActions) {
      unawaited(router.push(action.location));
      await _wait(700);
      router.go('/');
      await _wait(500);
    }
    await _wait(1000);
    await _pauseFor('round $round');
  }

  // The two heaviest things that the app does.
  final art = await container.read(revealArtProvider.future);
  final reveal = Reveal(
    inn: container.read(innProvider).requireValue!,
    decorations: container.read(innDecorationsProvider).requireValue,
    grade: NightGrade.good,
    arrivals: const [
      RevealGuest(id: 'agnes_moss', name: 'A guest', isNew: true),
    ],
    timeAsleep: const Duration(hours: 7),
  );
  await _watched('video', () async {
    final result = await container.read(revealMakerProvider).video(reveal, art);
    if (result is! ExportedFile) throw StateError('No video: $result');
  });
  await container.read(revealExporterProvider).deleteExports();
  await _watched('speech to text', _listen);
}

/// Hears no words, but the whole model has to work to know that.
Future<void> _listen() async {
  final random = math.Random(1);
  final sound = Int16List.fromList([
    for (var i = 0; i < 10 * 16000; i++) random.nextInt(8000) - 4000,
  ]);
  final header = ByteData(44)..setUint32(0, 0x52494646); // RIFF
  final clip = File('${Directory.systemTemp.path}/perf.wav')
    ..writeAsBytesSync([
      ...header.buffer.asUint8List(),
      ...sound.buffer.asUint8List(),
    ]);
  try {
    final result = await NativeSpeechToText().transcribe(clip.path);
    if (result case TranscriptionFailed(:final problem)
        when problem != SpeechProblem.noSpeech) {
      throw StateError('Not transcribed: ${problem.name}');
    }
  } finally {
    clip.deleteSync();
  }
}

/// run.sh looks for the most memory that [action] takes.
Future<void> _watched(String name, Future<void> Function() action) async {
  print('PERF ready $name');
  final watch = Stopwatch()..start();
  await action();
  _report({'scene': name, 'ms': watch.elapsedMilliseconds});
  print('PERF ended $name');
  await _wait(2000);
}

Future<void> _pauseFor(String name) async {
  print('PERF ready $name');
  await _wait(6000);
}

/// Opens the inn for the night, with everything on that works at night.
Future<void> _night() async {
  final settings = await SettingsStore.open();
  await settings.write('recording.enabled', true);
  final container = await _open();
  await _until(() => _isShown(find.byType(HomeScreen)), 'home');
  // Without an app that is installed, nothing is blocked.
  final apps = await container.read(appBlockerProvider).blockableApps();
  await container.read(chosenAppsProvider.notifier).set([apps.first.id]);
  final now = DateTime.now();
  await container
      .read(scheduleRepositoryProvider)
      .save(
        SleepSchedule.everyDay(
          SleepPlan(
            bedtime: WallTime((now.hour + 23) % 24, now.minute),
            wakeTime: WallTime((now.hour + 9) % 24, now.minute),
          ),
        ),
      );
  await container.read(nightKeeperProvider).open();
  container.read(routerProvider).go('/night');
  await _until(
    () =>
        container.read(nightRecordingProvider) == RecordingStatus.recording &&
        container.read(nightBlockingProvider) == NightBlocking.on,
    'recording and blocking',
  );
  await _wait(5000);
  _report({
    'scene': 'night',
    'recording': container.read(nightRecordingProvider).name,
    'blocking': container.read(nightBlockingProvider).name,
  });
}
