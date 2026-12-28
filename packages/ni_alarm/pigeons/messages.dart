import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/messages.g.dart',
    dartPackageName: 'ni_alarm',
    kotlinOut: 'android/src/main/kotlin/com/solodevabu/ni_alarm/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.solodevabu.ni_alarm'),
  ),
)
enum AlarmPermission {
  /// Rings at the exact minute. Required.
  exactAlarms,

  /// Shows the ringing alarm with its buttons. Optional.
  notifications,

  /// Opens the alarm over the lock screen. Optional.
  fullScreen,
}

enum AlarmScheduling {
  scheduled,

  /// Exact alarms are not allowed.
  permissionMissing,

  /// The time is in the past.
  alreadyPassed,

  /// This phone or build cannot set alarms.
  unsupported,
}

/// Why the phone would keep the alarm silent.
enum AlarmSilence {
  /// The alarm volume is at zero.
  volume,

  /// Do Not Disturb is set to total silence.
  totalSilence,
}

enum AlarmPhase {
  /// Nothing will ring. The status says whether the last alarm was stopped or
  /// missed.
  none,
  scheduled,
  ringing,
  snoozed,
}

/// The words on the ringing alarm. They are saved with the plan, so the alarm
/// works while Flutter is not running.
class AlarmText {
  const new({
    required this.title,
    required this.stopLabel,
    required this.snoozeLabel,
  });

  final String title;
  final String stopLabel;
  final String snoozeLabel;
}

class PlanMessage {
  const new({
    required this.nightId,
    required this.localTime,
    required this.rampMs,
    required this.snoozeMs,
    required this.maxSnoozes,
    required this.ringForMs,
    required this.vibrate,
    required this.text,
  });

  final String nightId;

  /// Such as 2026-12-29T07:00, for java.time.LocalDateTime.
  final String localTime;
  final int rampMs;
  final int snoozeMs;
  final int maxSnoozes;
  final int ringForMs;

  /// Whether it also vibrates once the volume has risen.
  final bool vibrate;
  final AlarmText text;
}

class StatusMessage {
  const new({
    required this.phase,
    required this.snoozesLeft,
    this.nightId,
    this.nextRingMs,
    this.stoppedMs,
    this.missedMs,
  });

  final AlarmPhase phase;
  final int snoozesLeft;
  final String? nightId;
  final int? nextRingMs;
  final int? stoppedMs;
  final int? missedMs;
}

@HostApi()
abstract class AlarmHostApi {
  @async
  List<AlarmPermission> missingPermissions();

  @async
  bool requestPermission(AlarmPermission permission);

  @async
  List<AlarmSilence> silences();

  @async
  AlarmScheduling schedule(PlanMessage plan);

  @async
  void cancel();

  @async
  bool snooze();

  @async
  void stop();

  Stream<StatusMessage> statuses();
}
