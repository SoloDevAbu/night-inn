import 'package:flutter/foundation.dart';
import 'package:ni_blocking/src/messages.g.dart';

/// Which apps to block, and until when.
@immutable
class BlockingPlan {
  const new({
    required this.nightId,
    required this.appIds,
    required this.until,
    required this.screen,
  });

  final String nightId;
  final Set<String> appIds;
  final DateTime until;
  final BlockScreen screen;

  @override
  bool operator ==(Object other) =>
      other is BlockingPlan &&
      other.nightId == nightId &&
      setEquals(other.appIds, appIds) &&
      other.until.isAtSameMomentAs(until) &&
      other.screen == screen;

  @override
  int get hashCode => Object.hash(
    nightId,
    Object.hashAllUnordered(appIds),
    until.millisecondsSinceEpoch,
    screen,
  );
}

/// Something that happened while blocking.
@immutable
class BlockingEvent {
  const new({
    required this.id,
    required this.nightId,
    required this.at,
    required this.kind,
    this.appId,
  });

  /// Stable, so handling an event twice can be avoided.
  final String id;
  final String nightId;

  /// In UTC.
  final DateTime at;
  final BlockingEventKind kind;

  /// The app of an [BlockingEventKind.attempt]. Private: never log it or send
  /// it anywhere.
  final String? appId;

  @override
  bool operator ==(Object other) =>
      other is BlockingEvent &&
      other.id == id &&
      other.nightId == nightId &&
      other.at == at &&
      other.kind == kind &&
      other.appId == appId;

  @override
  int get hashCode => Object.hash(id, nightId, at, kind, appId);
}

/// Keeps chosen apps closed until morning.
///
/// The phone does the blocking, not Flutter, so it goes on when the app is
/// killed. That is why events are kept on the phone until [deleteEvents].
abstract interface class AppBlocker {
  Future<Set<BlockingPermission>> missingPermissions();

  /// Opens the system question or settings page. Returns false if there is
  /// none. Check [missingPermissions] again when the app is back in front.
  Future<bool> requestPermission(BlockingPermission permission);

  /// The installed apps that the user may choose, sorted by name.
  Future<List<BlockableApp>> blockableApps();

  /// A PNG, or null if the app is gone.
  Future<Uint8List?> appIcon(String appId);

  /// Starts blocking. A running plan is replaced only if this one starts.
  Future<BlockingStart> start(BlockingPlan plan);

  /// Ends blocking because the night is over or was cancelled. Does nothing
  /// if no plan is running.
  Future<void> stop();

  /// Ends blocking at once and records why. The block screen and the notice
  /// offer the same thing without Flutter.
  Future<void> emergencyUnlock();

  /// The plan that is running now, if any.
  Future<BlockingPlan?> activePlan();

  /// Everything that happened in a night, oldest first.
  Future<List<BlockingEvent>> events(String nightId);

  Future<void> deleteEvents(String nightId);

  /// Events from now on. Read [events] for the ones that were missed.
  Stream<BlockingEvent> newEvents();
}
