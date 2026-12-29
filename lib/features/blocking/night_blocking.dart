import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ni_blocking/ni_blocking.dart';
import 'package:night_inn/data/night/night_repository.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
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

  /// Something went wrong, so apps may or may not be blocked.
  unknown;

  /// Whether to offer the emergency unlock. Also when in doubt.
  bool get canUnlock => this == on || this == unknown;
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

  /// The night that was open when the app last looked.
  String? _openNightId;

  /// An unlock that is not saved in its night yet. The apps must stay open even
  /// if saving fails. The night is null if the app did not know of one.
  ({DateTime at, String? nightId})? _unsavedUnlock;

  /// The setting with the apps that were blocked in each night that is not
  /// settled, as the night and the app with a space in between. The user can
  /// choose other apps before the night is measured. Never leaves the phone.
  static const _blockedKey = 'blocking.nights';

  /// Nights that may still be discarded, which leaves their events behind.
  final Set<String> _seenNights = {};

  NightRepository get _nights => ref.read(nightRepositoryProvider);
  AppBlocker get _blocker => ref.read(appBlockerProvider);

  @override
  NightBlocking build() {
    final openNight = ref
        .watch(nightRepositoryProvider)
        .watchOpen()
        .map((night) => (night?.id, night?.stretches.length))
        .distinct()
        .listen((night) {
          _openNightId = night.$1;
          unawaited(sync());
        }, onError: _report);
    final events = ref.watch(appBlockerProvider).newEvents().listen((event) {
      if (event.kind == BlockingEventKind.emergencyUnlock) {
        _unsavedUnlock = (at: event.at, nightId: event.nightId);
      }
      unawaited(sync());
    }, onError: _report);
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
  Future<void> sync() => _waiting ??= _enqueue(() async {
    _waiting = null;
    if (!ref.mounted) return;
    final next = await _sync();
    if (ref.mounted) state = next;
  });

  /// Opens every app at once and says whether that worked. Never causes damage.
  Future<bool> emergencyUnlock() async {
    // Noted before anything can fail, so that nothing blocks the apps again.
    _unsavedUnlock = (at: ref.read(clockProvider)(), nightId: _openNightId);
    var isOpen = false;
    try {
      // Does not wait for its turn: nothing may delay an emergency.
      await _blocker.emergencyUnlock();
      isOpen = true;
      if (ref.mounted) state = NightBlocking.unlocked;
    } on Object catch (error, stack) {
      _report(error, stack);
    }
    // Saves the unlock, and stops the plan if it still runs.
    await sync();
    return isOpen || (ref.mounted && !state.canUnlock);
  }

  /// Deletes what the phone noted about [nightIds], with the names of the apps.
  /// The game keeps how often the user slipped.
  ///
  /// Returns false if any of it is still there, because it could not be saved
  /// in the night or could not be deleted.
  Future<bool> deleteEvents(Iterable<String> nightIds) async {
    var isGone = true;
    await _enqueue(() async {
      for (final id in nightIds) {
        try {
          final record = await _nights.load(id);
          if (record != null && record.result == null) await _saveEvents(id);
          await _blocker.deleteEvents(id);
        } on Object catch (error, stack) {
          _report(error, stack);
          isGone = false;
        }
      }
    });
    return isGone;
  }

  /// Call this once a night is settled. Which apps were blocked in it is of no
  /// use any more. Never throws.
  Future<void> forgetApps(String nightId) =>
      _enqueue(() => _keepBlockedApps((blockedIn) => blockedIn != nightId));

  /// One at a time, so that two runs never undo each other. [run] must not
  /// throw, or nothing would ever run again.
  Future<void> _enqueue(Future<void> Function() run) =>
      _last = _last.then((_) => run());

  Future<NightBlocking> _sync() async {
    final BlockingPlan? active;
    try {
      // Before the events: once no plan is running, no unlock can slip in
      // between reading them and starting again.
      active = await _blocker.activePlan();
    } on Object catch (error, stack) {
      _report(error, stack);
      return NightBlocking.unknown;
    }
    var isRunning = active != null;
    // Shown before anything else can fail, because it brings the unlock button.
    if (isRunning && ref.mounted) state = NightBlocking.on;
    try {
      if (isRunning && _hasUnsavedUnlock(active.nightId)) {
        await _blocker.stop();
        isRunning = false;
      }
      final night = await _nightToBlock();
      if (isRunning && active?.nightId != night?.id) {
        await _blocker.stop();
        isRunning = false;
      }
      final unread = await _saveAllEvents();
      await _saveUnlock();
      await _measureUse();
      if (night == null) return NightBlocking.off;
      if (await _isUnlocked(night.id)) {
        if (isRunning) await _blocker.stop();
        return NightBlocking.unlocked;
      }
      if (isRunning) return NightBlocking.on;
      // There may be an unlock among the events that could not be read.
      if (unread.contains(night.id)) return NightBlocking.unknown;
      return await _start(night);
    } on Object catch (error, stack) {
      _report(error, stack);
      if (isRunning) return NightBlocking.on;
      return _unsavedUnlock == null
          ? NightBlocking.unknown
          : NightBlocking.unlocked;
    }
  }

  /// The night during which apps belong closed, if it is one now.
  Future<Night?> _nightToBlock() async {
    final now = ref.read(clockProvider)();
    final open = await _nights.loadOpen();
    _openNightId = open?.id;
    return open == null ||
            open.isFromWrongClock(now) ||
            !now.isBefore(open.plan.wakeTime)
        ? null
        : open;
  }

  /// Saves an unlock that the phone may not have noted, such as when its plan
  /// was lost already.
  Future<void> _saveUnlock() async {
    final unlock = _unsavedUnlock;
    if (unlock == null) return;
    // Its own night, which may be closed by now. The time cannot tell which one
    // that is, because the clock can be changed.
    final nightId = unlock.nightId ?? _openNightId;
    var isDone = true;
    if (nightId != null) {
      try {
        final record = await _nights.load(nightId);
        if (record != null && record.result == null) {
          await _addEvents(nightId, [EmergencyUnlocked(unlock.at)]);
        }
      } on Object catch (error, stack) {
        _report(error, stack);
        // No use to anyone once another night is open.
        isDone = _openNightId != null && _openNightId != nightId;
      }
    }
    // The user may have unlocked again in the meantime.
    if (_unsavedUnlock == unlock) {
      _unsavedUnlock = isDone ? null : (at: unlock.at, nightId: nightId);
    }
  }

  bool _hasUnsavedUnlock(String nightId) => switch (_unsavedUnlock) {
    null => false,
    final unlock => unlock.nightId == null || unlock.nightId == nightId,
  };

  /// An unlock holds even if the night was closed and opened again. Locking
  /// someone out of their phone a second time could be dangerous.
  Future<bool> _isUnlocked(String nightId) async {
    if (_hasUnsavedUnlock(nightId)) return true;
    final record = await _nights.load(nightId);
    return record?.night.events.any(_isUnlock) ?? false;
  }

  Future<NightBlocking> _start(Night night) async {
    final chosen = ref.read(chosenAppsProvider).toSet();
    if (chosen.isEmpty) return NightBlocking.nothingChosen;
    // Before they are blocked, in case the app is stopped right after.
    await _keepBlockedApps((id) => id != night.id, {
      for (final app in chosen) '${night.id} $app',
    });
    final result = await _blocker.start(
      BlockingPlan(
        nightId: night.id,
        appIds: chosen,
        until: night.plan.wakeTime,
        screen: blockScreenOf(night.plan.date),
        notice: blockingNotice,
      ),
    );
    // The user may have unlocked while the phone was starting.
    if (_hasUnsavedUnlock(night.id)) {
      await _blocker.stop();
      return NightBlocking.unlocked;
    }
    return switch (result) {
      BlockingStart.started => NightBlocking.on,
      BlockingStart.permissionMissing => NightBlocking.permissionMissing,
      BlockingStart.nothingToBlock => NightBlocking.nothingChosen,
      BlockingStart.alreadyOver => NightBlocking.off,
      BlockingStart.unsupported => NightBlocking.unsupported,
    };
  }

  /// Saves the events of every night that is not settled. Returns the nights
  /// for which that failed, so that one of them does not hold up the rest.
  Future<Set<String>> _saveAllEvents() async {
    final unsettled = {
      for (final night in await _nights.loadUnsettled()) night.id,
    };
    final failed = <String>{};
    for (final id in unsettled) {
      try {
        await _saveEvents(id);
      } on Object catch (error, stack) {
        _report(error, stack);
        failed.add(id);
      }
    }
    // A discarded night is in no list, so the user could never delete these.
    for (final id in _seenNights.difference(unsettled)) {
      try {
        if (await _nights.load(id) == null) await _blocker.deleteEvents(id);
        _seenNights.remove(id);
      } on Object catch (error, stack) {
        _report(error, stack);
      }
    }
    _seenNights.addAll(unsettled);
    return failed;
  }

  /// After an emergency unlock nothing is blocked, so the time that the user
  /// then spent in their chosen apps would count as sleep. The phone knows it.
  /// It costs nothing else, and time in any other app is never looked at.
  Future<void> _measureUse() async {
    final unsettled = await _nights.loadUnsettled();
    final ids = {for (final night in unsettled) night.id};
    await _keepBlockedApps(ids.contains);
    for (final night in unsettled) {
      final closedAt = night.closedAt;
      final unlock = night.events.where(_isUnlock).firstOrNull;
      if (closedAt == null || unlock == null || !closedAt.isAfter(unlock.at)) {
        continue;
      }
      try {
        final uses = await _blocker.timeInApps(
          _blockedIn(night.id),
          from: unlock.at,
          to: closedAt,
        );
        await _nights.change(night.id, (night) => night.withAppUse(uses));
      } on Object catch (error, stack) {
        // Then the user gets the benefit of the doubt.
        _report(error, stack);
      }
    }
  }

  List<String> _readBlockedApps() =>
      switch (ref.read(settingsStoreProvider).read(_blockedKey)) {
        final List<Object?> lines => lines.cast(),
        _ => const [],
      };

  /// Empty if nothing was blocked or if that could not be saved. Then the user
  /// gets the benefit of the doubt.
  Set<String> _blockedIn(String nightId) => {
    for (final line in _readBlockedApps())
      if (line.startsWith('$nightId ')) line.substring(nightId.length + 1),
  };

  /// Drops the apps of all nights but those that [keeps] wants, and adds
  /// [more]. A failure must not stop blocking, so it is only reported.
  Future<void> _keepBlockedApps(
    bool Function(String nightId) keeps, [
    Set<String> more = const {},
  ]) async {
    if (!ref.mounted) return;
    try {
      final before = _readBlockedApps();
      final after = [
        for (final line in before)
          if (keeps(line.split(' ').first)) line,
        ...more,
      ];
      if (listEquals(before, after)) return;
      await ref.read(settingsStoreProvider).write(_blockedKey, after);
    } on Object catch (error, stack) {
      _report(error, stack);
    }
  }

  /// Leaves out which app it was. See [NightEvent].
  Future<void> _saveEvents(String nightId) async => await _addEvents(nightId, [
    for (final event in await _blocker.events(nightId))
      ?switch (event.kind) {
        BlockingEventKind.attempt => BlockedAppOpened(event.at),
        BlockingEventKind.emergencyUnlock => EmergencyUnlocked(event.at),
        BlockingEventKind.interrupted || BlockingEventKind.finished => null,
      },
  ]);

  Future<void> _addEvents(String nightId, List<NightEvent> happened) async {
    if (happened.isEmpty) return;
    var isFirstUnlock = false;
    await _nights.change(nightId, (night) {
      final events = [...night.events];
      for (final event in happened) {
        // The app and the phone may both have noted the same unlock, at
        // slightly different times.
        final isKnown = _isUnlock(event)
            ? events.any(_isUnlock)
            : events.contains(event);
        if (!isKnown) events.add(event);
      }
      if (events.length == night.events.length) return null;
      isFirstUnlock = events.any(_isUnlock) && !night.events.any(_isUnlock);
      // Not withEvent, because the inn may have closed before the app heard of
      // the last event.
      return Night(
        id: night.id,
        plan: night.plan,
        stretches: night.stretches,
        events: events,
      );
    });
    // Once it is saved, so that the app and the block screen count it once.
    if (isFirstUnlock && ref.mounted) {
      ref
          .read(telemetryProvider)
          .track(const AnalyticsEvent.emergencyUnlockUsed());
    }
  }

  static bool _isUnlock(NightEvent event) => event is EmergencyUnlocked;

  void _report(Object error, StackTrace stack) {
    // The app is shutting down, so nothing works any more.
    if (!ref.mounted) return;
    reportBlockingFailure(error, stack);
  }
}

void reportBlockingFailure(Object error, StackTrace stack) =>
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'night_inn',
        context: ErrorDescription('while blocking apps'),
      ),
    );
