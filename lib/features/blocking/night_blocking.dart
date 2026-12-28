import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ni_blocking/ni_blocking.dart';
import 'package:night_inn/data/night/night_repository.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/features/blocking/block_screen_content.dart';
import 'package:night_inn/features/native/native.dart';

/// The ids of the apps to block at night. Private: never log them or send them
/// anywhere.
final NotifierProvider<SettingNotifier<List<String>>, List<String>>
chosenAppsProvider = settingProvider('blocking.apps', const <String>[]);

/// How blocking is doing right now.
enum NightBlocking {
  /// No night is under way.
  off,
  on,

  /// The user needed their apps. They stay open for the rest of the night.
  unlocked,
  nothingChosen,
  permissionMissing,
  unsupported,
}

/// Blocks the chosen apps while a night is open, and writes what happened into
/// the night. Keep it running from the start of the app.
final nightBlockingProvider =
    NotifierProvider<NightBlockingNotifier, NightBlocking>(
      NightBlockingNotifier.new,
    );

class NightBlockingNotifier extends Notifier<NightBlocking> {
  Future<void> _last = Future.value();
  Future<void>? _waiting;

  NightRepository get _nights => ref.read(nightRepositoryProvider);
  AppBlocker get _blocker => ref.read(appBlockerProvider);

  @override
  NightBlocking build() {
    final openNight = ref
        .watch(nightRepositoryProvider)
        .watchOpen()
        .map((night) => (night?.id, night?.stretches.length))
        .distinct()
        .listen((_) => sync(), onError: _report);
    final events = ref
        .watch(appBlockerProvider)
        .newEvents()
        .listen((_) => sync(), onError: _report);
    // The user may come back from granting a permission.
    final lifecycle = AppLifecycleListener(onResume: sync);
    ref
      ..onDispose(openNight.cancel)
      ..onDispose(events.cancel)
      ..onDispose(lifecycle.dispose);
    return NightBlocking.off;
  }

  /// Makes the phone block what it should right now, and copies attempts and
  /// emergency unlocks into every night that is not settled yet.
  ///
  /// Wait for this before settling a night, or what happened while the app was
  /// not running is missed. A failure is reported and never thrown, because the
  /// morning has to come anyway.
  Future<void> sync() => _waiting ??= _last = _last.then((_) async {
    _waiting = null;
    if (!ref.mounted) return;
    try {
      final next = await _sync();
      if (ref.mounted) state = next;
    } on Object catch (error, stack) {
      _report(error, stack);
    }
  });

  /// Opens every app at once. Never causes damage. Throws if the phone refuses.
  Future<void> emergencyUnlock() async {
    // Does not wait for its turn: nothing may delay an emergency.
    await _blocker.emergencyUnlock();
    if (ref.mounted) state = NightBlocking.unlocked;
    await sync();
  }

  Future<NightBlocking> _sync() async {
    final now = ref.read(clockProvider)();
    final chosen = ref.read(chosenAppsProvider).toSet();
    final nights = _nights;
    final blocker = _blocker;

    // Before the events: once no plan is running, no unlock can slip in between
    // reading them and starting again.
    final active = await blocker.activePlan();
    for (final night in await nights.loadUnsettled()) {
      await _saveEvents(nights, blocker, night.id);
    }

    final open = await nights.loadOpen();
    if (open != null && open.id == active?.nightId) {
      if (!open.isFromWrongClock(now)) return NightBlocking.on;
    }
    if (active != null) await blocker.stop();
    if (open == null ||
        open.isFromWrongClock(now) ||
        !now.isBefore(open.plan.wakeTime)) {
      return NightBlocking.off;
    }
    // Even if the night was closed and opened again. Locking someone out of
    // their phone a second time could be dangerous.
    if (open.events.any((event) => event is EmergencyUnlocked)) {
      return NightBlocking.unlocked;
    }
    if (chosen.isEmpty) return NightBlocking.nothingChosen;

    final result = await blocker.start(
      BlockingPlan(
        nightId: open.id,
        appIds: chosen,
        until: open.plan.wakeTime,
        screen: blockScreenOf(open.plan.date),
        notice: blockingNotice,
      ),
    );
    return switch (result) {
      BlockingStart.started => NightBlocking.on,
      BlockingStart.permissionMissing => NightBlocking.permissionMissing,
      BlockingStart.nothingToBlock => NightBlocking.nothingChosen,
      BlockingStart.alreadyOver => NightBlocking.off,
      BlockingStart.unsupported => NightBlocking.unsupported,
    };
  }

  /// Leaves out which app it was. See [NightEvent].
  static Future<void> _saveEvents(
    NightRepository nights,
    AppBlocker blocker,
    String nightId,
  ) async {
    final happened = <NightEvent>[
      for (final event in await blocker.events(nightId))
        ?switch (event.kind) {
          BlockingEventKind.attempt => BlockedAppOpened(event.at),
          BlockingEventKind.emergencyUnlock => EmergencyUnlocked(event.at),
          BlockingEventKind.interrupted || BlockingEventKind.finished => null,
        },
    ];
    if (happened.isEmpty) return;
    await nights.change(nightId, (night) {
      final missing = happened.toSet().difference(night.events.toSet());
      if (missing.isEmpty) return null;
      // Not withEvent, because the inn may have closed before the app heard of
      // the last event.
      return Night(
        id: night.id,
        plan: night.plan,
        stretches: night.stretches,
        events: [...night.events, ...missing],
      );
    });
  }

  void _report(Object error, StackTrace stack) => FlutterError.reportError(
    FlutterErrorDetails(
      exception: error,
      stack: stack,
      library: 'night_inn',
      context: ErrorDescription('while blocking apps'),
    ),
  );
}
