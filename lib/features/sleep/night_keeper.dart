import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ni_alarm/ni_alarm.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/features/blocking/blocking.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/sleep/sleep_routes.dart';

/// Opens and closes the inn, also when no screen is there to do it. Runs from
/// the start of the app.
final nightKeeperProvider = Provider<NightKeeper>((ref) {
  final keeper = NightKeeper(ref);
  final lifecycle = AppLifecycleListener(onResume: keeper.tend);
  final alarm = ref
      .watch(gentleAlarmProvider)
      .statuses()
      .listen(keeper._onAlarm);
  ref
    ..onDispose(lifecycle.dispose)
    ..onDispose(alarm.cancel);
  unawaited(keeper._start());
  return keeper;
});

/// Saves whether a night is open. Blocking, the alarm and recording watch the
/// open night and follow it by themselves. Only the sounds are stopped here,
/// because they also play without a night.
final class NightKeeper {
  new(this._ref);

  final Ref _ref;
  Future<void> _lastJob = Future.value();

  /// Opens the inn for the night that is under way, or for the next one.
  Future<Night> open() => _inTurn(() async {
    // A forgotten night from yesterday would count as still open.
    await _tend();
    final open = await _ref.read(nightRepositoryProvider).loadOpen();
    if (open != null) return open;
    final schedule = await _ref.read(scheduleRepositoryProvider).load();
    if (schedule == null) throw StateError('There is no bedtime yet');
    return await _openCurrent(schedule);
  });

  /// Closes the inn, then shows the morning if the night is over.
  Future<void> close(String nightId) =>
      _inTurn(() => _close(nightId, _ref.read(clockProvider)()));

  /// Closes a night that the user forgot, and drops one from a wrong clock.
  Future<void> tend() => _inTurn(() async {
    if (await _tend() case final ended?) await _showMorning(ended.id);
  });

  Future<void> _start() => _inTurn(() async {
    if (await _tend() case final ended?) {
      await _showMorning(ended.id);
    } else if (await _ref.read(nightRepositoryProvider).loadOpen() != null) {
      // The app was killed or the phone restarted during the night.
      _go(nightLocation);
    }
  });

  void _onAlarm(AlarmStatus status) {
    final AlarmStatus(:phase, :nightId, :stoppedAt) = status;
    if (phase != AlarmPhase.none || stoppedAt == null) return;
    unawaited(
      _inTurn(() async {
        final open = await _ref.read(nightRepositoryProvider).loadOpen();
        if (open == null || open.id != nightId) return;
        // The alarm keeps its last status, so this can be an old one from
        // before the user went back to sleep.
        if (stoppedAt.isBefore(open.stretches.last.from)) return;
        await _close(open.id, stoppedAt, isAwake: true);
      }),
    );
  }

  /// Runs one job after the other, so that the alarm, a tap and the start of
  /// the app cannot act on the same night at once.
  Future<T> _inTurn<T>(Future<T> Function() job) {
    final result = _lastJob.then((_) => job());
    // Whoever waits for the result gets the error. The next job still runs.
    _lastJob = result.then((_) {}, onError: (_, _) {});
    return result;
  }

  Future<void> _showMorning(String nightId) async {
    // The score needs what happened while the app was not running.
    await _ref.read(nightBlockingProvider.notifier).sync();
    _go(morningLocation(nightId));
    await _stopSounds();
  }

  /// Rain that made way for the alarm would start again once it is stopped.
  Future<void> _stopSounds() => _ref.read(ambientPlayerProvider).stop();

  void _go(String location) => _ref.read(routerProvider).go(location);

  /// After a flight east, the alarm rings long before the planned end. Whoever
  /// stops it [isAwake] all the same.
  Future<void> _close(
    String nightId,
    DateTime at, {
    bool isAwake = false,
  }) async {
    final nights = _ref.read(nightRepositoryProvider);
    final now = _ref.read(clockProvider)();
    // Gone if it was from a wrong clock.
    if (await nights.load(nightId) == null) return;
    final night = await nights.change(
      nightId,
      (night) =>
          night.isOpen ? night.closeIfOverdue(now) ?? night.close(at) : null,
    );
    if (isAwake || night.canSettle(now)) return await _showMorning(nightId);
    _go(nightLocation);
    await _stopSounds();
  }

  /// Returns the night if it ended just now.
  Future<Night?> _tend() async {
    final nights = _ref.read(nightRepositoryProvider);
    final now = _ref.read(clockProvider)();
    final open = await nights.loadOpen();
    if (open == null) return null;
    if (open.isFromWrongClock(now)) {
      // Or the clock is wrong now, and the night is right. Then it waits.
      if (await _isClockBehind(now)) return null;
      await nights.discard(open.id);
      await _makeUpForWrongClock(now);
      return null;
    }
    if (open.closeIfOverdue(now) == null) return null;
    return await nights.change(open.id, (night) => night.closeIfOverdue(now));
  }

  /// Whether an earlier night ended after [now], which cannot be.
  Future<bool> _isClockBehind(DateTime now) async {
    final streak = await _ref.read(streakRepositoryProvider).load();
    final unsettled = await _ref.read(nightRepositoryProvider).loadUnsettled();
    return [
      // A night can be settled a while before its planned wake time.
      ?streak.lastNight?.wakeTime.subtract(Night.earlyWake),
      for (final night in unsettled) ?night.closedAt,
    ].any((ended) => ended.isAfter(now));
  }

  /// The user did open the inn, only not for the right night. Opens the real
  /// one, or keeps it from counting as missed if it is over.
  Future<void> _makeUpForWrongClock(DateTime now) async {
    final schedule = await _ref.read(scheduleRepositoryProvider).load();
    if (schedule == null) return;
    final zone = _ref.read(timeZoneProvider);
    final streaks = _ref.read(streakRepositoryProvider);
    final current = schedule.currentOrNext(
      now,
      zone,
      lastSettled: (await streaks.load()).lastNight,
    );
    if (!now.isBefore(current.bedtime.subtract(Night.earlyBed))) {
      await _openCurrent(schedule);
      return;
    }

    var date = zone.dateAt(now);
    while (schedule.nightOf(date, zone).wakeTime.isAfter(now)) {
      date = date.addDays(-1);
    }
    final unsettled = await _ref.read(nightRepositoryProvider).loadUnsettled();
    // Excusing a night means that no earlier one can pay out any more.
    if (unsettled.any((night) => night.plan.date <= date)) return;
    final passed = schedule.nightOf(date, zone);
    await streaks.change((streak) => streak.excuse(passed));
  }

  Future<Night> _openCurrent(SleepSchedule schedule) async {
    final now = _ref.read(clockProvider)();
    final streak = await _ref.read(streakRepositoryProvider).load();
    return await _ref
        .read(nightRepositoryProvider)
        .open(
          Night.open(
            id: _ref.read(newIdProvider)(),
            plan: schedule.currentOrNext(
              now,
              _ref.read(timeZoneProvider),
              lastSettled: streak.lastNight,
            ),
            at: now,
          ),
        );
  }
}
