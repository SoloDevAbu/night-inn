import 'dart:math' as math;

import 'package:night_inn/domain/core/seeded_random.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/time/local_date.dart';

/// Who is at the inn on [today]: whoever came last, then regulars who take
/// turns from day to day. Nobody ever leaves for good, so an inn that has met
/// guests is never empty.
///
/// [arrivals] are those whom the last night brought. They get their beds before
/// the guests that friends sent on the same day, who can be more than fit.
List<String> guestsInHouse({
  required GuestBook book,
  required Inn inn,
  required LocalDate today,
  required bool Function(String guestId) hasArt,
  Iterable<String> arrivals = const [],
}) {
  // More would only stand in each other's way.
  const perArea = 3;
  const most = 12;
  final room = math.min(most, inn.areas.length * perArea);

  final entries = [
    for (final entry in book.entries.values)
      if (hasArt(entry.guestId)) entry,
  ];
  if (entries.isEmpty) return const [];
  final lastArrival = entries
      .map((entry) => entry.lastVisit)
      .reduce((a, b) => a > b ? a : b);
  final day = today.daysSince(LocalDate(2026, 1, 1));
  final turns = {
    for (final entry in entries)
      entry.guestId: SeededRandom.from([
        inn.seed,
        day,
        ...entry.guestId.codeUnits,
      ]).nextInt(1 << 31),
  };
  entries.sort((a, b) {
    final aIsNew = a.lastVisit == lastArrival;
    final bIsNew = b.lastVisit == lastArrival;
    if (aIsNew != bIsNew) return aIsNew ? -1 : 1;
    if (aIsNew) {
      final aEarnedIt = arrivals.contains(a.guestId);
      if (aEarnedIt != arrivals.contains(b.guestId)) return aEarnedIt ? -1 : 1;
    }
    final byTurn = turns[a.guestId]!.compareTo(turns[b.guestId]!);
    return byTurn != 0 ? byTurn : a.guestId.compareTo(b.guestId);
  });
  return [for (final entry in entries.take(room)) entry.guestId];
}
