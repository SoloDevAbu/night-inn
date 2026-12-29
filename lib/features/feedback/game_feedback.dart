import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ni_alarm/ni_alarm.dart';
import 'package:ni_sounds/ni_sounds.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/alarm/alarm.dart';
import 'package:night_inn/features/feedback/feedback_settings.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/recording/recording.dart';
import 'package:night_inn/features/sleep/sleep.dart';
import 'package:night_inn/features/sounds/sounds.dart';
import 'package:night_inn/game/effects/game_cue.dart';

/// Whether a night is open or the alarm rings. Also while that is not known
/// yet.
final _isNightProvider = Provider<bool>((ref) {
  final noNight = switch (ref.watch(openNightProvider)) {
    AsyncData(value: null) => true,
    _ => false,
  };
  final noAlarm = switch (ref.watch(alarmStatusProvider)) {
    AsyncData(:final value) => value.phase != AlarmPhase.ringing,
    _ => false,
  };
  return !(noNight && noAlarm);
});

final _isRecordingProvider = Provider<bool>(
  (ref) => switch (ref.watch(nightRecordingProvider)) {
    RecordingStatus.recording || RecordingStatus.paused => true,
    _ => false,
  },
);

/// Whether the inn must be silent and still.
final _isAsleepProvider = Provider<bool>((ref) {
  final isNight = ref.watch(_isNightProvider);
  return ref.watch(_isRecordingProvider) || isNight;
});

/// Whether the night is over but its recording, or the rain and the fire, are
/// still being stopped. That takes the phone a moment, and the guests may be
/// faster.
final _isEndingProvider = Provider<bool>((ref) {
  final isOn = ref.watch(soundEffectsProvider);
  final isNight = ref.watch(_isNightProvider);
  final isRecording = ref.watch(_isRecordingProvider);
  final hasAmbient = switch (ref.watch(ambientStatusProvider)) {
    AsyncData(:final value) => value.state != AmbientState.stopped,
    _ => false,
  };
  return isOn && !isNight && (isRecording || hasAmbient);
});

/// Whether a sound may be heard now. Not over the rain and the fire either,
/// because then somebody is falling asleep.
final _maySoundProvider = Provider<bool>((ref) {
  // Everything is watched in any case, so that the answer is known by the time
  // that somebody turns the sounds on.
  final isOn = ref.watch(soundEffectsProvider);
  final isAsleep = ref.watch(_isAsleepProvider);
  final noAmbient = switch (ref.watch(ambientStatusProvider)) {
    AsyncData(:final value) => value.state == AmbientState.stopped,
    _ => false,
  };
  return isOn && noAmbient && !isAsleep;
});

/// Answers what happens in the game with a sound and a tick of the phone. Runs
/// from the start of the app.
final feedbackProvider = Provider<GameFeedback>((ref) {
  final feedback = GameFeedback._(ref);
  final player = ref.watch(effectPlayerProvider);
  final nights = ref.watch(nightRepositoryProvider);
  int? coins;
  var isFirst = true;
  DateTime? newest;
  final wallet = ref.watch(walletRepositoryProvider).watch().listen((wallet) {
    final before = coins;
    coins = wallet.coins;
    if (before != null && wallet.coins > before) {
      feedback.play(GameCue.coins);
    }
  });
  // By the night and not by the guests, because the same ones may come again.
  final arrivals = nights.watchLastArrivalMorning().listen((morning) {
    final before = newest;
    final isNew =
        morning != null && (before == null || morning.isAfter(before));
    if (isNew) newest = morning;
    if (isNew && !isFirst) feedback.play(GameCue.bell);
    isFirst = false;
  });
  ref
    ..onDispose(wallet.cancel)
    ..onDispose(arrivals.cancel)
    // Letting go of the sounds also cuts off the one that is playing, such as
    // the tap that has just opened the inn.
    ..listen(_maySoundProvider, fireImmediately: true, (_, maySound) {
      unawaited(
        maySound
            ? player.prepare([for (final cue in GameCue.values) cue.asset])
            : player.release(),
      );
    });
  return feedback;
});

final class GameFeedback {
  new _(this._ref);

  final Ref _ref;

  /// Two cues within this time belong to the same moment.
  static const Duration oneMoment = Duration(milliseconds: 400);

  /// How long a cue waits for the night to end, see [_isEndingProvider]. Any
  /// later, nobody would know what it is for.
  static const Duration patience = Duration(seconds: 5);
  static const Duration _pause = Duration(milliseconds: 60);

  ({GameCue cue, DateTime at})? _last;

  /// The most special cue that waits for the night to end.
  GameCue? _waiting;

  /// Call it when something has worked out, not when it is only tapped.
  void play(GameCue cue) {
    if (!_isVisible) return;
    if (!cue.isTouch) {
      final now = _ref.read(clockProvider)();
      final last = _last;
      if (last != null &&
          now.difference(last.at).abs() < oneMoment &&
          cue.index <= last.cue.index) {
        return;
      }
      _last = (cue: cue, at: now);
    }
    unawaited(cue.isTouch ? _sound(cue) : _announce(cue));
    _tick(cue.touch);
  }

  /// Answers a finger on a control.
  void touch(PixelTouch touch) {
    switch (touch) {
      case PixelTouch.tap:
        play(GameCue.tap);
      case PixelTouch.switchOn:
        play(GameCue.switchOn);
      case PixelTouch.switchOff:
        play(GameCue.switchOff);
      case PixelTouch.step:
        // A sound for every step would rattle.
        _tick(CueTouch.light);
    }
  }

  /// Lets the user feel what they have just turned on.
  void sampleTick() => _tick(CueTouch.light);

  /// Lets the user hear what they have just turned on.
  Future<void> sampleSound() => _sound(GameCue.switchOn, tries: 10);

  /// Plays a [cue] that is not the answer to a finger, so it can come a little
  /// later.
  Future<void> _announce(GameCue cue) async {
    final waiting = _waiting;
    if (waiting != null) {
      if (cue.index > waiting.index) _waiting = cue;
      return;
    }
    _waiting = cue;
    for (
      var left = patience;
      left > Duration.zero && _ref.read(_isEndingProvider);
      left -= _pause
    ) {
      await Future<void>.delayed(_pause);
      if (!_ref.mounted) return;
    }
    final chosen = _waiting ?? cue;
    _waiting = null;
    await _sound(chosen, tries: 10);
  }

  /// The sounds take a moment to load after a night, and that is just when the
  /// guests ring, so there can be more than one of these [tries].
  Future<void> _sound(GameCue cue, {int tries = 1}) async {
    for (var left = tries; left > 0; left--) {
      if (!_ref.mounted || !_isVisible || !_ref.read(_maySoundProvider)) return;
      if (await _ref.read(effectPlayerProvider).play(cue.asset)) return;
      if (left > 1) await Future<void>.delayed(_pause);
    }
  }

  void _tick(CueTouch touch) {
    if (!_ref.read(vibrationProvider) || _ref.read(_isAsleepProvider)) return;
    // These follow the phone's own setting for touches.
    switch (touch) {
      case CueTouch.none:
        break;
      case CueTouch.light:
        unawaited(HapticFeedback.selectionClick());
      case CueTouch.medium:
        unawaited(HapticFeedback.mediumImpact());
    }
  }

  /// Coins can also come in while the app is in the background.
  static bool get _isVisible =>
      switch (WidgetsBinding.instance.lifecycleState) {
        // Also in the moment before the app is fully back.
        AppLifecycleState.resumed || AppLifecycleState.inactive || null => true,
        AppLifecycleState.hidden ||
        AppLifecycleState.paused ||
        AppLifecycleState.detached => false,
      };
}
