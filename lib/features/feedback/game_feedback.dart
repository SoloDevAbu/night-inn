import 'dart:async';

import 'package:flutter/foundation.dart';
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

/// Whether the inn must be silent and still: a night is open, something is
/// recorded or the alarm rings. Also while that is not known yet.
final _isAsleepProvider = Provider<bool>((ref) {
  final noNight = switch (ref.watch(openNightProvider)) {
    AsyncData(value: null) => true,
    _ => false,
  };
  final noAlarm = switch (ref.watch(alarmStatusProvider)) {
    AsyncData(:final value) => value.phase != AlarmPhase.ringing,
    _ => false,
  };
  final noRecording = switch (ref.watch(nightRecordingProvider)) {
    RecordingStatus.recording || RecordingStatus.paused => false,
    _ => true,
  };
  return !(noNight && noAlarm && noRecording);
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
  List<String>? guests;
  final wallet = ref.watch(walletRepositoryProvider).watch().listen((wallet) {
    final before = coins;
    coins = wallet.coins;
    if (before != null && wallet.coins > before) {
      feedback.play(GameCue.coins);
    }
  });
  final arrivals = nights.watchLastArrivals().listen((arrivals) {
    final before = guests;
    guests = arrivals;
    if (before != null &&
        arrivals.isNotEmpty &&
        !listEquals(arrivals, before)) {
      feedback.play(GameCue.bell);
    }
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

  ({GameCue cue, DateTime at})? _last;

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
    unawaited(_sound(cue, canWait: !cue.isTouch));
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
  Future<void> sampleSound() => _sound(GameCue.switchOn, canWait: true);

  /// The sounds take a moment to load after a night, and that is just when the
  /// guests ring. Such a cue [canWait], but the answer to a finger cannot.
  Future<void> _sound(GameCue cue, {required bool canWait}) async {
    for (var tries = canWait ? 10 : 1; tries > 0; tries--) {
      if (!_ref.mounted || !_ref.read(_maySoundProvider)) return;
      if (await _ref.read(effectPlayerProvider).play(cue.asset)) return;
      if (tries > 1) {
        await Future<void>.delayed(const Duration(milliseconds: 60));
      }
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
