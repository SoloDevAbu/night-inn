import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/messages.g.dart',
    dartPackageName: 'ni_blocking',
    kotlinOut:
        'android/src/main/kotlin/com/solodevabu/ni_blocking/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.solodevabu.ni_blocking'),
  ),
)
/// What blocking needs from the user before it can work.
enum BlockingPermission {
  /// Shows which app is open. Required.
  usageAccess,

  /// Draws the block screen over other apps. Required.
  overlay,

  /// Shows the notice with the emergency unlock button. Optional.
  notifications,

  /// Keeps the phone from ending blocking, recording or the sounds overnight to
  /// save battery. Optional.
  unrestrictedBattery,
}

enum BlockingStart {
  started,

  /// A required permission is missing.
  permissionMissing,

  /// None of the chosen apps is installed and allowed to be blocked.
  nothingToBlock,

  /// The plan ends in the past.
  alreadyOver,

  /// This phone or build cannot block apps.
  unsupported,
}

enum BlockingEventKind {
  /// The user opened a blocked app and saw the block screen.
  attempt,

  /// The user ended blocking early. This never causes damage.
  emergencyUnlock,

  /// Blocking could not watch for a while, for example because a permission was
  /// taken away or the phone was off.
  interrupted,

  /// Morning came.
  finished,
}

class AppMessage {
  const new({required this.id, required this.name});

  final String id;
  final String name;
}

/// The words on the notice that Android shows while apps are blocked.
class BlockingNotice {
  const new({
    required this.title,
    required this.message,
    required this.actionLabel,
  });

  final String title;
  final String message;

  /// Starts the emergency unlock.
  final String actionLabel;
}

/// The words and picture on the block screen. They are saved with the plan, so
/// the screen works while Flutter is not running.
class BlockScreen {
  const new({
    required this.title,
    required this.message,
    required this.closeLabel,
    required this.unlockLabel,
    this.imageAsset,
  });

  final String title;
  final String message;

  /// Leaves the blocked app.
  final String closeLabel;

  /// Starts the emergency unlock.
  final String unlockLabel;

  /// A Flutter asset key.
  final String? imageAsset;
}

class PlanMessage {
  const new({
    required this.nightId,
    required this.appIds,
    required this.untilMs,
    required this.screen,
    required this.notice,
  });

  final String nightId;
  final List<String> appIds;
  final int untilMs;
  final BlockScreen screen;
  final BlockingNotice notice;
}

class EventMessage {
  const new({
    required this.id,
    required this.nightId,
    required this.atMs,
    required this.kind,
    this.appId,
  });

  final String id;
  final String nightId;
  final int atMs;
  final BlockingEventKind kind;
  final String? appId;
}

/// A time during which one of some apps was in front.
class UseMessage {
  const new({required this.fromMs, required this.toMs});

  final int fromMs;
  final int toMs;
}

@HostApi()
abstract class BlockingHostApi {
  @async
  List<BlockingPermission> missingPermissions();

  @async
  bool requestPermission(BlockingPermission permission);

  @async
  bool usesSystemPicker();

  @async
  List<String>? pickApps(List<String> chosenIds);

  @async
  List<AppMessage> blockableApps();

  @async
  Uint8List? appIcon(String appId);

  @async
  BlockingStart start(PlanMessage plan);

  @async
  void stop();

  @async
  void emergencyUnlock();

  @async
  PlanMessage? activePlan();

  @async
  List<EventMessage> events(String nightId);

  @async
  void deleteEvents(String nightId);

  @async
  List<UseMessage> timeInApps(List<String> appIds, int fromMs, int toMs);

  Stream<EventMessage> newEvents();
}
