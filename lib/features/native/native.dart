/// The native plugins, for every feature that needs one.
library;

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ni_alarm/ni_alarm.dart';
import 'package:ni_alarm/ni_alarm_fake.dart';
import 'package:ni_blocking/ni_blocking.dart';
import 'package:ni_blocking/ni_blocking_fake.dart';
import 'package:ni_health/ni_health.dart';
import 'package:ni_health/ni_health_fake.dart';
import 'package:ni_media/ni_media.dart';
import 'package:ni_media/ni_media_fake.dart';
import 'package:ni_night/ni_night.dart';
import 'package:ni_night/ni_night_fake.dart';
import 'package:ni_sounds/ni_sounds.dart';
import 'package:ni_sounds/ni_sounds_fake.dart';
import 'package:ni_speech/ni_speech.dart';
import 'package:ni_speech/ni_speech_fake.dart';
import 'package:ni_widget/ni_widget.dart';
import 'package:ni_widget/ni_widget_fake.dart';
import 'package:night_inn/data/providers.dart';

/// Plays all plugins with fakes, for trying out screens with
/// `flutter run --dart-define=FAKE_PLUGINS=true`. A release never does.
const bool _useFakes = !kReleaseMode && bool.fromEnvironment('FAKE_PLUGINS');

final ambientPlayerProvider = Provider<AmbientPlayer>(
  (ref) => _useFakes
      ? FakeAmbientPlayer(now: ref.watch(clockProvider))
      : NativeAmbientPlayer(),
);

final appBlockerProvider = Provider<AppBlocker>(
  (ref) => _useFakes
      ? FakeAppBlocker(now: ref.watch(clockProvider))
      : NativeAppBlocker(),
);

final effectPlayerProvider = Provider<EffectPlayer>(
  (_) => _useFakes ? FakeEffectPlayer() : NativeEffectPlayer(),
);

final gentleAlarmProvider = Provider<GentleAlarm>(
  (ref) => _useFakes
      ? FakeGentleAlarm(now: ref.watch(clockProvider))
      : NativeGentleAlarm(),
);

final innWidgetProvider = Provider<InnWidget>(
  (ref) => _useFakes
      ? FakeInnWidget(now: ref.watch(clockProvider))
      : NativeInnWidget(),
);

final nightRecorderProvider = Provider<NightRecorder>(
  (ref) => _useFakes
      ? FakeNightRecorder(now: ref.watch(clockProvider))
      : NativeNightRecorder(),
);

final revealExporterProvider = Provider<RevealExporter>(
  (_) => _useFakes ? FakeRevealExporter() : NativeRevealExporter(),
);

final sleepHealthProvider = Provider<SleepHealth>(
  (_) => _useFakes ? FakeSleepHealth() : NativeSleepHealth(),
);

final speechToTextProvider = Provider<SpeechToText>(
  (_) => _useFakes ? FakeSpeechToText() : NativeSpeechToText(),
);
