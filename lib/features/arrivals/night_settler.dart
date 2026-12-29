import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/game/game_repository.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/features/blocking/blocking.dart';
import 'package:night_inn/features/events/events.dart';
import 'package:night_inn/features/guests/guests.dart';

/// How paying out finished nights went.
enum Settling {
  fine,

  /// The night is safe and is tried again when the app is opened, or before.
  failed,
}

/// Pays out every finished night: guests, coins, streak and free repairs. Keep
/// it running from the start of the app.
///
/// Nothing else may settle nights, except `SavedGameRepository.replaceWith`.
/// Before it restores a backup, it settles old nights into the inn that goes.
final nightSettlerProvider = NotifierProvider<NightSettler, Settling>(
  NightSettler.new,
);

class NightSettler extends Notifier<Settling> {
  Future<void> _last = Future.value();
  Future<void>? _waiting;
  Timer? _next;

  @override
  Settling build() {
    // Tells when a night closes, and answers once at the start, which finds the
    // nights that ended just before the app was killed.
    final closing = ref
        .watch(nightRepositoryProvider)
        .watchOpen()
        .listen((_) => unawaited(settle()), onError: _report);
    final lifecycle = AppLifecycleListener(
      onShow: settle,
      onHide: () => _next?.cancel(),
    );
    ref
      ..onDispose(closing.cancel)
      ..onDispose(lifecycle.dispose)
      ..onDispose(() => _next?.cancel());
    return Settling.fine;
  }

  /// Settles what is ready, oldest first, and comes back for a night that was
  /// closed too early. Calling it again does no harm. Never throws: a failure
  /// is reported and shows in the state.
  Future<void> settle() => _waiting ??= _last = _last.then((_) async {
    _waiting = null;
    if (!ref.mounted) return;
    Settling result;
    try {
      await _settleAll();
      result = Settling.fine;
    } on Object catch (error, stack) {
      _report(error, stack);
      result = Settling.failed;
    }
    if (ref.mounted) state = result;
  });

  Future<void> _settleAll() async {
    _next?.cancel();
    if (await _nextReady() == null || !ref.mounted) return;

    // What happened while the app was not running counts as well.
    await ref.read(nightBlockingProvider.notifier).sync();
    if (!ref.mounted) return;
    final GuestCatalog catalog;
    final EventCalendar calendar;
    try {
      catalog = await ref.read(guestCatalogProvider.future);
      if (!ref.mounted) return;
      calendar = await ref.read(eventCalendarProvider.future);
    } on Object {
      // Or the next try would only get the same error again.
      if (ref.mounted) {
        ref
          ..invalidate(guestCatalogProvider)
          ..invalidate(eventCalendarProvider);
      }
      rethrow;
    }

    while (ref.mounted) {
      final night = await _nextReady();
      if (night == null || !ref.mounted) return;
      final telemetry = ref.read(telemetryProvider);
      final outcome = await ref
          .read(gameRepositoryProvider)
          .settle(
            night.id,
            now: ref.read(clockProvider)(),
            catalog: catalog.guests,
            // By the evening that the night belongs to, however late it is
            // settled.
            activeEventIds: calendar.idsOn(night.plan.date),
          );
      switch (outcome) {
        case NightSettled(:final morning):
          if (ref.mounted) {
            await ref.read(nightBlockingProvider.notifier).forgetApps(night.id);
          }
          for (final guest in morning.arrivals) {
            telemetry.track(AnalyticsEvent.guestArrived(guest.rarity));
          }
        case AlreadySettled() || NightNotCounted():
          break;
        case TooEarlyToSettle() || EarlierNightWaiting():
          // The clock or the nights changed just now, so look again.
          unawaited(settle());
          return;
      }
    }
  }

  /// The night to settle now. If it is too early for the next one, sets a timer
  /// for it and returns null.
  Future<Night?> _nextReady() async {
    final unsettled = await ref.read(nightRepositoryProvider).loadUnsettled();
    if (!ref.mounted) return null;
    final now = ref.read(clockProvider)();
    // Only the oldest may be settled, because a later one would keep it from
    // ever paying.
    final night = unsettled.firstOrNull;
    if (night == null || night.isOpen) return null;
    if (night.canSettle(now)) return night;
    _next?.cancel();
    // Showing the app settles anyway.
    if (_isHidden) return null;
    _next = Timer(
      night.plan.wakeTime.subtract(Night.earlyWake).difference(now),
      settle,
    );
    return null;
  }

  static bool get _isHidden => switch (WidgetsBinding.instance.lifecycleState) {
    AppLifecycleState.hidden ||
    AppLifecycleState.paused ||
    AppLifecycleState.detached => true,
    AppLifecycleState.inactive || AppLifecycleState.resumed || null => false,
  };

  void _report(Object error, StackTrace stack) {
    // The app is shutting down, so nothing works any more.
    if (!ref.mounted) return;
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'night_inn',
        context: ErrorDescription('while settling a night'),
      ),
    );
  }
}
