import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ni_alarm/ni_alarm.dart';
import 'package:ni_blocking/ni_blocking.dart';
import 'package:ni_health/ni_health.dart';
import 'package:ni_media/ni_media.dart';
import 'package:ni_night/ni_night.dart';
import 'package:ni_sounds/ni_sounds.dart';
import 'package:ni_speech/ni_speech.dart';
import 'package:ni_widget/ni_widget.dart';

/// Proves that every plugin is registered and answers in the types that Dart
/// expects. A missing Android side throws a PlatformException. What the answers
/// should be is up to each plugin's own tests.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final calls = <String, Future<Object?> Function()>{
    'ni_alarm': () => NativeGentleAlarm().statuses().first,
    'ni_blocking': () => NativeAppBlocker().missingPermissions(),
    'ni_health': () => NativeSleepHealth().availability(),
    'ni_media': () => NativeRevealExporter().deleteExports(),
    'ni_night': () => NativeNightRecorder().states().first,
    'ni_sounds': () => NativeAmbientPlayer().statuses().first,
    'ni_speech': () => NativeSpeechToText().transcribe('/no/such/clip.wav'),
    'ni_widget': () => NativeInnWidget().canRequestPin(),
  };
  for (final MapEntry(key: plugin, value: call) in calls.entries) {
    testWidgets('$plugin answers', (_) async {
      await expectLater(call(), completes);
    });
  }
}
