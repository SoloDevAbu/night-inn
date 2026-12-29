import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:ni_blocking/ni_blocking.dart';
import 'package:ni_blocking/ni_blocking_fake.dart';
import 'package:ni_blocking/src/messages.g.dart';

/// Runs the same expectations against the fake and against the native client,
/// whose Android side is played by the fake. So the two cannot drift apart, and
/// everything that crosses to Android and back is checked.
void main() {
  group('fake', () => _contract((phone) => phone));
  group('native', () => _contract((phone) => NativeAppBlocker(_Host(phone))));
}

void _contract(AppBlocker Function(FakeAppBlocker phone) create) {
  late DateTime now;
  late FakeAppBlocker phone;
  late AppBlocker blocker;

  final bedtime = DateTime.utc(2026, 12, 28, 17);
  final morning = DateTime.utc(2026, 12, 29, 1, 30);
  final screen = BlockScreen(
    title: 'The inn is closed',
    message: 'Your guests are asleep.',
    closeLabel: 'Good night',
    unlockLabel: 'Emergency',
    imageAsset: 'assets/block.png',
  );
  final notice = BlockingNotice(
    title: 'Night Inn',
    message: 'Your apps are closed until morning',
    actionLabel: 'Emergency unlock',
  );
  const reels = 'com.example.reels';

  BlockingPlan plan({
    String nightId = 'night-1',
    Set<String> appIds = const {reels},
    DateTime? until,
  }) => BlockingPlan(
    nightId: nightId,
    appIds: appIds,
    until: until ?? morning,
    screen: screen,
    notice: notice,
  );

  setUp(() {
    now = bedtime;
    phone = FakeAppBlocker(now: () => now);
    blocker = create(phone);
  });

  test('keeps the whole plan', () async {
    expect(await blocker.activePlan(), isNull);
    expect(await blocker.start(plan()), BlockingStart.started);
    expect(await blocker.activePlan(), plan());
    expect((await blocker.activePlan())!.until.isUtc, isTrue);
  });

  test('takes the end of the night in local time too', () async {
    await blocker.start(plan(until: morning.toLocal()));
    expect((await blocker.activePlan())!.until, morning);
  });

  test('reports attempts live and keeps them for later', () async {
    final live = <BlockingEvent>[];
    final subscription = blocker.newEvents().listen(live.add);
    addTearDown(subscription.cancel);
    await blocker.start(plan());
    now = DateTime.utc(2026, 12, 28, 20);

    expect(phone.openApp(reels), isTrue);
    expect(phone.openApp('com.example.chirps'), isFalse);

    final event = BlockingEvent(
      id: 'event-1',
      nightId: 'night-1',
      at: now,
      kind: BlockingEventKind.attempt,
      appId: reels,
    );
    await pumpEventQueue();
    expect(live, [event]);
    expect(await blocker.events('night-1'), [event]);
    expect(await blocker.events('night-2'), isEmpty);
  });

  test('ends in the morning', () async {
    await blocker.start(plan());
    phone.interrupt();
    now = morning;
    expect(phone.openApp(reels), isFalse);
    expect(await blocker.activePlan(), isNull);
    expect((await blocker.events('night-1')).map((event) => event.kind), [
      BlockingEventKind.interrupted,
      BlockingEventKind.finished,
    ]);
  });

  test('emergency unlock opens every app and says why', () async {
    await blocker.start(plan());
    await blocker.emergencyUnlock();
    expect(phone.openApp(reels), isFalse);
    expect(await blocker.activePlan(), isNull);
    final event = (await blocker.events('night-1')).single;
    expect(event.kind, BlockingEventKind.emergencyUnlock);
    expect(event.appId, isNull);
  });

  test('emergency unlock and stop are harmless without a plan', () async {
    await blocker.emergencyUnlock();
    await blocker.stop();
    expect(await blocker.events('night-1'), isEmpty);
  });

  test('stopping ends the plan without an event', () async {
    await blocker.start(plan());
    await blocker.stop();
    expect(await blocker.activePlan(), isNull);
    expect(await blocker.events('night-1'), isEmpty);
  });

  test('refuses a plan that cannot work and keeps the old one', () async {
    await blocker.start(plan());
    expect(
      await blocker.start(plan(nightId: 'night-2', until: bedtime)),
      BlockingStart.alreadyOver,
    );
    expect(
      await blocker.start(plan(nightId: 'night-2', appIds: {'com.gone'})),
      BlockingStart.nothingToBlock,
    );
    phone.startProblem = BlockingStart.unsupported;
    expect(
      await blocker.start(plan(nightId: 'night-2')),
      BlockingStart.unsupported,
    );
    expect(await blocker.activePlan(), plan());
  });

  test('needs usage access and the overlay only', () async {
    phone.granted.clear();
    expect(
      await blocker.missingPermissions(),
      BlockingPermission.values.toSet(),
    );
    await blocker.requestPermission(BlockingPermission.usageAccess);
    expect(await blocker.start(plan()), BlockingStart.permissionMissing);
    await blocker.requestPermission(BlockingPermission.overlay);
    expect(await blocker.start(plan()), BlockingStart.started);
    expect(await blocker.missingPermissions(), {
      BlockingPermission.notifications,
      BlockingPermission.unrestrictedBattery,
    });
  });

  test('a refused permission stays missing', () async {
    phone
      ..granted.clear()
      ..grantsWhenAsked = false;
    await blocker.requestPermission(BlockingPermission.overlay);
    expect(
      await blocker.missingPermissions(),
      contains(BlockingPermission.overlay),
    );
  });

  test('lists apps by name, with icons', () async {
    phone.apps.insert(
      0,
      const BlockableApp(id: 'com.example.zap', name: 'Zap'),
    );
    final apps = await blocker.blockableApps();
    expect(apps.map((app) => app.name), ['Chirps', 'Endless Reels', 'Zap']);
    expect(await blocker.appIcon(apps.first.id), isNotEmpty);
    expect(await blocker.appIcon('com.gone'), isNull);
  });

  test('leaves the choice to the system where it has its own list', () async {
    expect(await blocker.usesSystemPicker(), isFalse);
    expect(await blocker.pickApps({reels}), isNull);

    phone
      ..hasSystemPicker = true
      ..picks = {reels};
    expect(await blocker.usesSystemPicker(), isTrue);
    expect(await blocker.pickApps({}), {reels});
    expect(await blocker.blockableApps(), isEmpty);
    expect(await blocker.appIcon(reels), isNull);
    phone.picks = null;
    expect(await blocker.pickApps({reels}), isNull);
  });

  test('an app does not show its name when it is logged', () async {
    final app = (await blocker.blockableApps()).first;
    expect('$app', isNot(contains(app.name)));
    expect('$app', isNot(contains(app.id)));
  });

  test('tells when chosen apps were open, and nothing about others', () async {
    DateTime at(int hour) => DateTime.utc(2026, 12, 28, hour);
    phone
      ..useApp(reels, from: at(18), to: at(20))
      ..useApp('com.example.chirps', from: at(20), to: at(21))
      ..useApp(reels, from: at(22), to: at(23));
    Future<List<AppUse>> used(int from, int to) =>
        blocker.timeInApps({reels}, from: at(from), to: at(to));
    expect(await used(17, 23), [
      (from: at(18), to: at(20)),
      (from: at(22), to: at(23)),
    ]);
    expect(await used(19, 22), [(from: at(19), to: at(20))]);
    expect((await used(19, 22)).single.from.isUtc, isTrue);
    expect(await used(20, 22), isEmpty);
  });

  test('deletes the events of one night only', () async {
    for (final nightId in ['night-1', 'night-2']) {
      await blocker.start(plan(nightId: nightId));
      phone.openApp(reels);
    }
    await blocker.deleteEvents('night-1');
    expect(await blocker.events('night-1'), isEmpty);
    expect(await blocker.events('night-2'), hasLength(1));
  });
}

class _Host extends BlockingHostApi {
  new(this._phone);

  final FakeAppBlocker _phone;

  @override
  Future<List<BlockingPermission>> missingPermissions() async =>
      (await _phone.missingPermissions()).toList();

  @override
  Future<bool> requestPermission(BlockingPermission permission) =>
      _phone.requestPermission(permission);

  @override
  Future<bool> usesSystemPicker() => _phone.usesSystemPicker();

  @override
  Future<List<String>?> pickApps(List<String> chosenIds) async =>
      (await _phone.pickApps(chosenIds.toSet()))?.toList();

  @override
  Future<List<AppMessage>> blockableApps() async => [
    for (final app in await _phone.blockableApps())
      AppMessage(id: app.id, name: app.name),
  ];

  @override
  Future<Uint8List?> appIcon(String appId) => _phone.appIcon(appId);

  @override
  Future<BlockingStart> start(PlanMessage plan) => _phone.start(
    BlockingPlan(
      nightId: plan.nightId,
      appIds: plan.appIds.toSet(),
      until: DateTime.fromMillisecondsSinceEpoch(plan.untilMs, isUtc: true),
      screen: plan.screen,
      notice: plan.notice,
    ),
  );

  @override
  Future<List<UseMessage>> timeInApps(
    List<String> appIds,
    int fromMs,
    int toMs,
  ) async => [
    for (final use in await _phone.timeInApps(
      appIds.toSet(),
      from: DateTime.fromMillisecondsSinceEpoch(fromMs, isUtc: true),
      to: DateTime.fromMillisecondsSinceEpoch(toMs, isUtc: true),
    ))
      UseMessage(
        fromMs: use.from.millisecondsSinceEpoch,
        toMs: use.to.millisecondsSinceEpoch,
      ),
  ];

  @override
  Future<void> stop() => _phone.stop();

  @override
  Future<void> emergencyUnlock() => _phone.emergencyUnlock();

  @override
  Future<PlanMessage?> activePlan() async {
    final plan = await _phone.activePlan();
    if (plan == null) return null;
    return PlanMessage(
      nightId: plan.nightId,
      appIds: plan.appIds.toList(),
      untilMs: plan.until.millisecondsSinceEpoch,
      screen: plan.screen,
      notice: plan.notice,
    );
  }

  @override
  Future<List<EventMessage>> events(String nightId) async =>
      (await _phone.events(nightId)).map(_message).toList();

  @override
  Future<void> deleteEvents(String nightId) => _phone.deleteEvents(nightId);

  @override
  Stream<EventMessage> newEvents() => _phone.newEvents().map(_message);

  EventMessage _message(BlockingEvent event) => EventMessage(
    id: event.id,
    nightId: event.nightId,
    atMs: event.at.millisecondsSinceEpoch,
    kind: event.kind,
    appId: event.appId,
  );
}
