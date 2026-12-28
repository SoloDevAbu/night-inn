import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/messages.g.dart',
    dartPackageName: 'ni_health',
    kotlinOut: 'android/src/main/kotlin/com/solodevabu/ni_health/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.solodevabu.ni_health'),
  ),
)
enum HealthAvailability {
  available,

  /// Health Connect must be installed or updated first.
  needsInstall,

  /// This phone or build cannot use Health Connect.
  unsupported,
}

enum HealthPermission { readSleep, writeSleep }

enum HealthProblem {
  permissionMissing,

  /// Health Connect is missing, too old or not supported.
  unavailable,

  /// Health Connect reported an error. Trying again later may work.
  failed,
}

class PermissionsMessage {
  const new({required this.granted, this.problem});

  final List<HealthPermission> granted;
  final HealthProblem? problem;
}

class AwakeMessage {
  const new({required this.startMs, required this.endMs});

  final int startMs;
  final int endMs;
}

class SessionMessage {
  const new({
    required this.id,
    required this.startMs,
    required this.endMs,
    required this.fromNightInn,
    required this.awake,
    this.startOffsetMinutes,
    this.endOffsetMinutes,
  });

  final String id;
  final int startMs;
  final int endMs;
  final bool fromNightInn;
  final List<AwakeMessage> awake;
  final int? startOffsetMinutes;
  final int? endOffsetMinutes;
}

class ReadMessage {
  const new({required this.sessions, this.problem});

  final List<SessionMessage> sessions;
  final HealthProblem? problem;
}

@HostApi()
abstract class HealthHostApi {
  @async
  HealthAvailability availability();

  @async
  bool openInstallPage();

  @async
  PermissionsMessage grantedPermissions();

  @async
  PermissionsMessage requestPermissions(List<HealthPermission> permissions);

  @async
  bool openSettings();

  @async
  ReadMessage readSleep(int fromMs, int toMs);

  @async
  HealthProblem? writeSleep(SessionMessage session);

  @async
  HealthProblem? deleteAllSleep();
}
