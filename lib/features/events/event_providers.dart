import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/wall_time.dart';
import 'package:night_inn/features/events/event_calendar.dart';

/// The seasonal events of the year.
final eventCalendarProvider = FutureProvider<EventCalendar>(
  (_) async => EventCalendar.parse(
    await rootBundle.loadString('assets/content/events/events.json'),
  ),
  // The file is part of the app, so another try would fail as well.
  retry: (_, _) => null,
);

/// The user's local date, read again at midnight, whenever a screen starts to
/// need it and when the app comes back.
final Provider<LocalDate> todayProvider = Provider.autoDispose<LocalDate>((
  ref,
) {
  final lifecycle = AppLifecycleListener(onShow: ref.invalidateSelf);
  ref.onDispose(lifecycle.dispose);
  final now = ref.watch(clockProvider)();
  final zone = ref.watch(timeZoneProvider);
  final today = zone.dateAt(now);
  final midnight = Timer(
    zone.instantOf(today.addDays(1), WallTime(0, 0)).difference(now),
    ref.invalidateSelf,
  );
  ref.onDispose(midnight.cancel);
  return today;
});

/// What is on today, or null between the events.
final Provider<AsyncValue<Festival?>> currentFestivalProvider =
    Provider.autoDispose<AsyncValue<Festival?>>((ref) {
      final today = ref.watch(todayProvider);
      return ref
          .watch(eventCalendarProvider)
          .whenData((calendar) => calendar.on(today));
    });
