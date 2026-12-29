import 'dart:typed_data';

import 'package:ni_blocking/src/app_blocker.dart';
import 'package:ni_blocking/src/messages.g.dart';

/// The phone's own blocking.
class NativeAppBlocker implements AppBlocker {
  new([BlockingHostApi? host]) : _host = host ?? BlockingHostApi();

  final BlockingHostApi _host;

  @override
  Future<Set<BlockingPermission>> missingPermissions() async =>
      (await _host.missingPermissions()).toSet();

  @override
  Future<bool> requestPermission(BlockingPermission permission) =>
      _host.requestPermission(permission);

  @override
  Future<bool> usesSystemPicker() => _host.usesSystemPicker();

  @override
  Future<Set<String>?> pickApps(Set<String> chosenIds) async =>
      (await _host.pickApps(chosenIds.toList()))?.toSet();

  @override
  Future<List<BlockableApp>> blockableApps() async => [
    for (final app in await _host.blockableApps())
      BlockableApp(id: app.id, name: app.name),
  ];

  @override
  Future<Uint8List?> appIcon(String appId) => _host.appIcon(appId);

  @override
  Future<BlockingStart> start(BlockingPlan plan) => _host.start(
    PlanMessage(
      nightId: plan.nightId,
      appIds: plan.appIds.toList(),
      untilMs: plan.until.millisecondsSinceEpoch,
      screen: plan.screen,
      notice: plan.notice,
    ),
  );

  @override
  Future<void> stop() => _host.stop();

  @override
  Future<void> emergencyUnlock() => _host.emergencyUnlock();

  @override
  Future<BlockingPlan?> activePlan() async {
    final plan = await _host.activePlan();
    if (plan == null) return null;
    return BlockingPlan(
      nightId: plan.nightId,
      appIds: plan.appIds.toSet(),
      until: _instant(plan.untilMs),
      screen: plan.screen,
      notice: plan.notice,
    );
  }

  @override
  Future<List<BlockingEvent>> events(String nightId) async =>
      (await _host.events(nightId)).map(_event).toList();

  @override
  Future<void> deleteEvents(String nightId) => _host.deleteEvents(nightId);

  @override
  Future<List<AppUse>> timeInApps(
    Set<String> appIds, {
    required DateTime from,
    required DateTime to,
  }) async => [
    for (final use in await _host.timeInApps(
      appIds.toList(),
      from.millisecondsSinceEpoch,
      to.millisecondsSinceEpoch,
    ))
      (from: _instant(use.fromMs), to: _instant(use.toMs)),
  ];

  @override
  Stream<BlockingEvent> newEvents() => _host.newEvents().map(_event);

  static DateTime _instant(int ms) =>
      DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);

  BlockingEvent _event(EventMessage event) => BlockingEvent(
    id: event.id,
    nightId: event.nightId,
    at: _instant(event.atMs),
    kind: event.kind,
    appId: event.appId,
  );
}
