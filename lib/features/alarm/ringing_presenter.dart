import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ni_alarm/ni_alarm.dart';
import 'package:night_inn/features/alarm/alarm_status.dart';
import 'package:night_inn/features/home/home.dart';

const ringingLocation = '/ringing';

/// Shows the ringing screen over whatever is open when the alarm starts, or
/// when the app is opened while it rings. Without permission for notifications
/// this is the only place to stop it.
final ringingPresenterProvider = Provider<void>((ref) {
  final router = ref.watch(routerProvider);
  final delegate = router.routerDelegate;

  void show() {
    // At startup there is no screen yet to put it on.
    if (!ref.mounted || delegate.currentConfiguration.isEmpty) return;
    final status = ref.read(alarmStatusProvider).value;
    if (status?.phase != AlarmPhase.ringing || isRingingOnTop(router)) return;
    unawaited(router.push<void>(ringingLocation));
  }

  // Another feature may open its own screen at the same time, so this looks
  // again after every move, once that move is over.
  void showSoon() => scheduleMicrotask(show);

  ref
    ..onDispose(() => delegate.removeListener(showSoon))
    ..listen(alarmStatusProvider.select((status) => status.value?.phase), (
      _,
      phase,
    ) {
      delegate.removeListener(showSoon);
      if (phase != AlarmPhase.ringing) return;
      delegate.addListener(showSoon);
      show();
    }, fireImmediately: true);
});

bool isRingingOnTop(GoRouter router) {
  final configuration = router.routerDelegate.currentConfiguration;
  return configuration.isNotEmpty &&
      router.state.matchedLocation == ringingLocation;
}
