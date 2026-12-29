import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/features/blocking/blocking.dart';

/// Lets a monster attack the inn soon after the user opened a blocked app. Keep
/// it running from the start of the app.
final monsterSenderProvider = Provider<MonsterSender>((ref) {
  final sender = MonsterSender._(ref);
  // Tells when blocking has added an opening to the night, and answers once at
  // the start.
  final openings = ref
      .watch(nightRepositoryProvider)
      .watchOpen()
      .map((night) => (night?.id, night?.events.length))
      .distinct()
      .listen((_) => unawaited(sender.send()), onError: _report);
  // Timers may stand still while the phone sleeps.
  final lifecycle = AppLifecycleListener(onResume: sender.send);
  ref
    ..onDispose(openings.cancel)
    ..onDispose(lifecycle.dispose)
    ..onDispose(sender._cancel);
  return sender;
});

final class MonsterSender {
  new _(this._ref);

  final Ref _ref;
  Future<void> _last = Future.value();
  Timer? _next;

  /// Sends the monsters that the open night has earned. Calling it again does
  /// no harm. Never throws: a failure is reported, and settling the night in
  /// the morning sends whatever is missing.
  Future<void> send() => _last = _last.then((_) async {
    if (!_ref.mounted) return;
    try {
      await _send();
    } on Object catch (error, stack) {
      if (_ref.mounted) _report(error, stack);
    }
  });

  Future<void> _send() async {
    _cancel();
    final nights = _ref.read(nightRepositoryProvider);
    if (((await nights.loadOpen())?.slips ?? 0) == 0 || !_ref.mounted) return;
    // The phone may know of an unlock that is not saved in the night yet.
    await _ref.read(nightBlockingProvider.notifier).sync();
    if (!_ref.mounted) return;
    final night = await nights.loadOpen();
    if (!_ref.mounted || night == null || night.slips == 0) return;
    final isUnlocked = night.events.any((event) => event is EmergencyUnlocked);
    // An unlock that could not be saved or read would come too late to undo the
    // damage. Settling the night sends the monsters if there was none.
    final blocking = _ref.read(nightBlockingProvider);
    if (blocking == NightBlocking.unknown ||
        (blocking == NightBlocking.unlocked && !isUnlocked)) {
      return;
    }
    final now = _ref.read(clockProvider)();
    // Such a night is discarded, and must not leave damage behind.
    if (night.isFromWrongClock(now)) return;

    // The user may have opened the app only to reach the emergency unlock. All
    // monsters wait for the newest opening, because they are sent together.
    final age = now.difference(
      night.events.whereType<BlockedAppOpened>().last.at,
    );
    // The clock may have been set back a little since, which [Night.slips]
    // forgives as well. An opening far in the future must not wait that long.
    if (!isUnlocked && age.abs() <= Night.unlockGrace) {
      _next = Timer(
        Night.unlockGrace - age + const Duration(seconds: 1),
        () => unawaited(send()),
      );
      return;
    }
    await _ref.read(gameRepositoryProvider).sendMonsters(night.id);
  }

  void _cancel() => _next?.cancel();
}

void _report(Object error, StackTrace stack) => FlutterError.reportError(
  FlutterErrorDetails(
    exception: error,
    stack: stack,
    library: 'night_inn',
    context: ErrorDescription('while sending monsters'),
  ),
);
