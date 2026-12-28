import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:ni_alarm/ni_alarm.dart';

/// Sets a real alarm where the phone allows it. A new install may not
/// have the permission, and then the phone has to refuse instead of crashing.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('sets and removes an alarm on the phone', (_) async {
    final alarm = NativeGentleAlarm();
    final missing = await alarm.missingPermissions();
    final at = DateTime.now().add(const Duration(hours: 8));
    final result = await alarm.schedule(
      AlarmPlan(
        nightId: 'integration-test',
        wakeAt: WallTime(at.year, at.month, at.day, at.hour, at.minute),
        text: AlarmText(
          title: 'Test',
          stopLabel: 'Stop',
          snoozeLabel: 'Snooze',
        ),
      ),
    );
    final status = await alarm.statuses().first;
    if (missing.contains(AlarmPermission.exactAlarms)) {
      expect(result, AlarmScheduling.permissionMissing);
      expect(status.phase, AlarmPhase.none);
    } else {
      expect(result, AlarmScheduling.scheduled);
      expect(status.phase, AlarmPhase.scheduled);
      expect(status.nextRing!.isAfter(DateTime.now()), isTrue);
    }
    await alarm.cancel();
    expect((await alarm.statuses().first).phase, AlarmPhase.none);
  });
}
