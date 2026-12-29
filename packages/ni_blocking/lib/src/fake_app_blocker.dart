import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:ni_blocking/src/app_blocker.dart';
import 'package:ni_blocking/src/messages.g.dart';

/// Blocks nothing. Tests and builds without native code play the user's part
/// through [openApp] and [tick].
class FakeAppBlocker implements AppBlocker {
  new({required this.now, List<BlockableApp>? apps})
    : apps =
          apps ??
          [
            const BlockableApp(id: 'com.example.chirps', name: 'Chirps'),
            const BlockableApp(id: 'com.example.reels', name: 'Endless Reels'),
          ];

  final DateTime Function() now;
  final List<BlockableApp> apps;
  final Set<BlockingPermission> granted = {...BlockingPermission.values};

  /// What the user does when asked for a permission.
  bool grantsWhenAsked = true;

  /// Set to true to play a phone that shows its own list of apps.
  bool hasSystemPicker = false;

  /// What the user picks in the system's list, or null to cancel.
  Set<String>? picks;

  /// Set to refuse every start for this reason.
  BlockingStart? startProblem;

  BlockingPlan? _plan;
  final List<BlockingEvent> _events = [];
  final List<({String appId, DateTime from, DateTime to})> _uses = [];
  final _controller = StreamController<BlockingEvent>.broadcast(sync: true);
  int _nextId = 1;

  /// The user opens an app. Returns whether the block screen appears.
  bool openApp(String appId) {
    tick();
    if (!(_plan?.appIds.contains(appId) ?? false)) return false;
    _record(BlockingEventKind.attempt, appId: appId);
    return true;
  }

  /// The user has an app open that is not blocked at the time.
  void useApp(String appId, {required DateTime from, required DateTime to}) =>
      _uses.add((appId: appId, from: from, to: to));

  /// The phone could not watch for a while.
  void interrupt() {
    if (_plan != null) _record(BlockingEventKind.interrupted);
  }

  /// Notices that time has passed.
  void tick() {
    final plan = _plan;
    if (plan == null || now().isBefore(plan.until)) return;
    _record(BlockingEventKind.finished);
    _plan = null;
  }

  void _record(BlockingEventKind kind, {String? appId}) {
    final event = BlockingEvent(
      id: 'event-${_nextId++}',
      nightId: _plan!.nightId,
      at: now().toUtc(),
      kind: kind,
      appId: appId,
    );
    _events.add(event);
    _controller.add(event);
  }

  @override
  Future<Set<BlockingPermission>> missingPermissions() async =>
      BlockingPermission.values.toSet().difference(granted);

  @override
  Future<bool> requestPermission(BlockingPermission permission) async {
    if (grantsWhenAsked) granted.add(permission);
    return true;
  }

  @override
  Future<bool> usesSystemPicker() async => hasSystemPicker;

  @override
  Future<Set<String>?> pickApps(Set<String> chosenIds) async =>
      hasSystemPicker ? picks : null;

  @override
  Future<List<BlockableApp>> blockableApps() async => hasSystemPicker
      ? []
      : ([...apps]..sort((a, b) => a.name.compareTo(b.name)));

  @override
  Future<Uint8List?> appIcon(String appId) async =>
      !hasSystemPicker && apps.any((app) => app.id == appId) ? _icon : null;

  @override
  Future<BlockingStart> start(BlockingPlan plan) async {
    tick();
    if (startProblem case final problem?) return problem;
    if (!granted.containsAll([
      BlockingPermission.usageAccess,
      BlockingPermission.overlay,
    ])) {
      return BlockingStart.permissionMissing;
    }
    if (!now().isBefore(plan.until)) return BlockingStart.alreadyOver;
    final appIds = plan.appIds.intersection({for (final app in apps) app.id});
    if (appIds.isEmpty) return BlockingStart.nothingToBlock;
    _plan = BlockingPlan(
      nightId: plan.nightId,
      appIds: appIds,
      until: plan.until.toUtc(),
      screen: plan.screen,
      notice: plan.notice,
    );
    return BlockingStart.started;
  }

  @override
  Future<void> stop() async {
    tick();
    _plan = null;
  }

  @override
  Future<void> emergencyUnlock() async {
    tick();
    if (_plan == null) return;
    _record(BlockingEventKind.emergencyUnlock);
    _plan = null;
  }

  @override
  Future<BlockingPlan?> activePlan() async {
    tick();
    return _plan;
  }

  @override
  Future<List<BlockingEvent>> events(String nightId) async => [
    for (final event in _events)
      if (event.nightId == nightId) event,
  ];

  @override
  Future<void> deleteEvents(String nightId) async =>
      _events.removeWhere((event) => event.nightId == nightId);

  @override
  Future<List<AppUse>> timeInApps(
    Set<String> appIds, {
    required DateTime from,
    required DateTime to,
  }) async => [
    for (final use in _uses)
      if (appIds.contains(use.appId) &&
          use.to.isAfter(from) &&
          use.from.isBefore(to))
        (
          from: use.from.isBefore(from) ? from : use.from,
          to: use.to.isAfter(to) ? to : use.to,
        ),
  ];

  @override
  Stream<BlockingEvent> newEvents() => _controller.stream;

  /// A single transparent pixel.
  static final Uint8List _icon = base64Decode(
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk'
    'YPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
  );
}
