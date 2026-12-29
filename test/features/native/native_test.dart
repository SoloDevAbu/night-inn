import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ni_alarm/ni_alarm.dart';
import 'package:ni_blocking/ni_blocking.dart';
import 'package:ni_health/ni_health.dart';
import 'package:ni_media/ni_media.dart';
import 'package:ni_night/ni_night.dart';
import 'package:ni_sounds/ni_sounds.dart';
import 'package:ni_speech/ni_speech.dart';
import 'package:ni_widget/ni_widget.dart';
import 'package:night_inn/features/native/native.dart';

void main() {
  test('the app uses the real plugins unless told otherwise', () {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    expect(container.read(ambientPlayerProvider), isA<NativeAmbientPlayer>());
    expect(container.read(appBlockerProvider), isA<NativeAppBlocker>());
    expect(container.read(effectPlayerProvider), isA<NativeEffectPlayer>());
    expect(container.read(gentleAlarmProvider), isA<NativeGentleAlarm>());
    expect(container.read(innWidgetProvider), isA<NativeInnWidget>());
    expect(container.read(nightRecorderProvider), isA<NativeNightRecorder>());
    expect(container.read(revealExporterProvider), isA<NativeRevealExporter>());
    expect(container.read(sleepHealthProvider), isA<NativeSleepHealth>());
    expect(container.read(speechToTextProvider), isA<NativeSpeechToText>());
  });
}
