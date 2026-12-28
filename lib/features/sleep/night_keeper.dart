import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ni_alarm/ni_alarm.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/features/alarm/alarm.dart';
import 'package:night_inn/features/blocking/blocking.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/recording/recording.dart';
import 'package:night_inn/features/sleep/sleep_routes.dart';

/// Opens and closes the inn, also when no screen is there to do it. Runs from
/// the start of the app.
final nightKeeperProvider = Provider<NightKeeper>((ref) {
  final keeper = NightKeeper(ref);
  final lifecycle = AppLifecycleListener(onResume: keeper.tend);
  ref
    ..onDispose(lifecycle.dispose)
    ..listen(alarmStatusProvider, fireImmediately: true, (_, status) {
      if (status case AsyncData(:final value)) keeper._onAlarm(value);
    });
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

  /// The user can go back to sleep after the morning, which ends the same night
  /// again.
  String? _lastFinishedId;

  /// Opens the inn for the night that is under way, or for the next one.
  Future<Night> open() => _inTurn(() async {
    // A forgotten night from yesterday would count as still open.
    await _tend();
    final open = await _ref.read(nightRepositoryProvider).loadOpen();
    if (open != null) return open;
    final schedule = await _ref.read(scheduleRepositoryProvider).load();
    if (schedule == null) throw StateError('There is no bedtime yet');
    final id = _ref.read(newIdProvider)();
    final night = await _openCurrent(schedule, id);
    // Otherwise it is an earlier night that goes on.
    if (night.id == id) {
      _ref
          .read(telemetryProvider)
          .track(
            AnalyticsEvent.nightStarted(
              blocking: _ref.read(chosenAppsProvider).isNotEmpty,
              recording: _ref.read(recordingEnabledProvider),
              alarm: _ref.read(alarmOnProvider),
            ),
          );
    }
    return night;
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
    if (status.stoppedAt == null) return;
    unawaited(
      _inTurn(() async {
        final open = await _ref.read(nightRepositoryProvider).loadOpen();
        if (open == null) return;
        if (_stoppedAt(status, open) case final at?) {
          await _close(open.id, at, isAwake: true);
        }
      }),
    );
  }

  /// When the user stopped the alarm of [open], or null if they did not.
  DateTime? _stoppedAt(AlarmStatus status, Night open) {
    final AlarmStatus(:phase, :nightId, :stoppedAt) = status;
    if (phase != AlarmPhase.none || nightId != open.id) return null;
    // The alarm keeps its last status, so this can be an old one from before
    // the user went back to sleep.
    if (stoppedAt?.isBefore(open.stretches.last.from) ?? true) return null;
    return stoppedAt;
  }

  /// Whether the alarm of [open] rings or still will, so that the user is
  /// probably asleep. That can be long after the planned end, because the alarm
  /// follows the clocks on a flight west.
  bool _isPending(AlarmStatus status, Night open, DateTime now) {
    final AlarmStatus(:phase, :nightId, :nextRing) = status;
    if (nightId != open.id) return false;
    if (phase == AlarmPhase.ringing) return true;
    // Without an answer for that long, it did not ring or nobody heard it.
    return nextRing != null && now.isBefore(nextRing.add(_ringFor));
  }

  /// As long as the alarm rings, see `AlarmPlan.ringFor`.
  static const _ringFor = Duration(minutes: 10);

  Future<AlarmStatus> _alarmStatus() async {
    try {
      return await _ref
          .read(alarmStatusProvider.future)
          .timeout(const Duration(seconds: 5));
    } on Object {
      // Nights must also end on a phone whose alarm does not work.
      return const AlarmStatus(phase: AlarmPhase.none);
    }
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

  /// After a flight, the alarm rings long before or after the planned end.
  /// Whoever stops it [isAwake] all the same.
  Future<void> _close(
    String nightId,
    DateTime at, {
    bool isAwake = false,
  }) async {
    final nights = _ref.read(nightRepositoryProvider);
    final now = _ref.read(clockProvider)();
    // Gone if it was from a wrong clock.
    final saved = (await nights.load(nightId))?.night;
    if (saved == null) return;
    // Otherwise the night was forgotten, and the user got up long before.
    final isKnown =
        isAwake ||
        saved.closeIfOverdue(now) == null ||
        _isPending(await _alarmStatus(), saved, now);
    final night = await nights.change(
      nightId,
      (night) => !night.isOpen
          ? null
          : isKnown
          ? night.close(at)
          : night.closeIfOverdue(now) ?? night.close(at),
    );
    if (isAwake || night.canSettle(now)) {
      if (saved.isOpen) {
        _trackEnd(
          nightId,
          isAwake
              ? NightEnd.alarm
              : isKnown
              ? NightEnd.user
              : NightEnd.recovered,
        );
      }
      return await _showMorning(nightId);
    }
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
    final alarm = await _alarmStatus();
    if (_isPending(alarm, open, now)) return null;
    final stoppedAt = _stoppedAt(alarm, open);
    final ended = await nights.change(
      open.id,
      (night) => stoppedAt == null
          ? night.closeIfOverdue(now)
          : night.isOpen
          ? night.close(stoppedAt)
          : null,
    );
    _trackEnd(open.id, stoppedAt == null ? NightEnd.recovered : NightEnd.alarm);
    return ended;
  }

  void _trackEnd(String nightId, NightEnd end) {
    if (nightId == _lastFinishedId) return;
    _lastFinishedId = nightId;
    _ref.read(telemetryProvider).track(AnalyticsEvent.nightFinished(end));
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
      // Goes on with the evening that was counted when the user opened the inn.
      await _openCurrent(schedule, _ref.read(newIdProvider)());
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

  Future<Night> _openCurrent(SleepSchedule schedule, String id) async {
    final now = _ref.read(clockProvider)();
    final streak = await _ref.read(streakRepositoryProvider).load();
    return await _ref
        .read(nightRepositoryProvider)
        .open(
          Night.open(
            id: id,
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
