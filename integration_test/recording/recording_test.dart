import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ni_night/ni_night.dart';

/// Checks the recorder inside the real app. What it hears is tested in
/// packages/ni_night/android/src/androidTest, where the microphone is allowed.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final recorder = NativeNightRecorder();

  testWidgets('finds its model and waits for the microphone', (_) async {
    final started = await recorder.start(
      RecordingPlan(
        nightId: 'night',
        until: DateTime.now().add(const Duration(hours: 8)),
        maxClipBytes: 1000000,
        notice: RecordingNotice(title: 'a', message: 'b', actionLabel: 'c'),
      ),
    );
    // Without the model it would be unsupported.
    expect(started, RecordingStart.permissionMissing);
    expect(await recorder.activeNight(), isNull);
    expect(await recorder.report('night'), isNull);
  });

  testWidgets('has nothing to play or delete at first', (_) async {
    expect(await recorder.sounds('night'), isEmpty);
    expect(await recorder.playClip('no-such-clip'), ClipPlayback.missing);
    await recorder.deleteClip('no-such-clip');
    await recorder.deleteAll();
  });
}
