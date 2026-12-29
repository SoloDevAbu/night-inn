import 'package:flutter/foundation.dart';
import 'package:ni_blocking/src/messages.g.dart';

/// An app that may be blocked. Apps that must stay usable, such as the phone,
/// settings, the launcher and Night Inn itself, are never offered.
///
/// It has no toString, so that it cannot end up in a log by accident.
@immutable
class BlockableApp {
  const new({required this.id, required this.name});

  /// Means nothing outside this plugin. Private: never log it or send it
  /// anywhere.
  final String id;
  final String name;

  @override
  bool operator ==(Object other) =>
      other is BlockableApp && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);
}

/// Which apps to block, and until when.
@immutable
class BlockingPlan {
  const new({
    required this.nightId,
    required this.appIds,
    required this.until,
    required this.screen,
    required this.notice,
  });

  final String nightId;
  final Set<String> appIds;

  /// An instant, although the alarm rings at a wall time. If the time zone
  /// changes in the night, the app starts the plan again with the new end when
  /// it is next opened. It opens at the latest when the user stops the alarm,
  /// and then ends the night with [AppBlocker.stop].
  final DateTime until;
  final BlockScreen screen;
  final BlockingNotice notice;

  @override
  bool operator ==(Object other) =>
      other is BlockingPlan &&
      other.nightId == nightId &&
      setEquals(other.appIds, appIds) &&
      other.until.isAtSameMomentAs(until) &&
      other.screen == screen &&
      other.notice == notice;

  @override
  int get hashCode => Object.hash(
    nightId,
    Object.hashAllUnordered(appIds),
    until.millisecondsSinceEpoch,
    screen,
    notice,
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

/// A time during which the user had an app open. Does not say which one.
typedef AppUse = ({DateTime from, DateTime to});

/// Keeps chosen apps closed until morning.
///
/// The phone does the blocking, not Flutter, so it goes on when the app is
/// killed. That is why events are kept on the phone until [deleteEvents].
abstract interface class AppBlocker {
  /// Which permissions exist and which are required depends on the platform.
  /// Only [start] decides whether blocking can work.
  Future<Set<BlockingPermission>> missingPermissions();

  /// Opens the system question or settings page. Returns false if there is
  /// none. Check [missingPermissions] again when the app is back in front.
  Future<bool> requestPermission(BlockingPermission permission);

  /// Whether the system shows its own list of apps. iOS does, and then tells
  /// no names or icons. Use [pickApps] if so, and [blockableApps] if not.
  Future<bool> usesSystemPicker();

  /// Opens the system's list with [chosenIds] selected. Returns the new choice,
  /// or null if the user cancelled or there is no such list.
  Future<Set<String>?> pickApps(Set<String> chosenIds);

  /// The installed apps that the user may choose, sorted by name. Empty if
  /// [usesSystemPicker].
  Future<List<BlockableApp>> blockableApps();

  /// A PNG, or null if the app is gone or its icon is not known.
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

  /// When any of [appIds] was in front of the user between [from] and [to],
  /// oldest first. Apart from them, it tells nothing about the phone.
  ///
  /// The phone forgets this after a few days. Empty if it does not know, or if
  /// the permission is missing.
  Future<List<AppUse>> timeInApps(
    Set<String> appIds, {
    required DateTime from,
    required DateTime to,
  });

  /// Events from now on. Read [events] for the ones that were missed.
  Stream<BlockingEvent> newEvents();
}
