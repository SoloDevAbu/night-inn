import 'dart:math' as math;

import 'package:night_inn/domain/inn/inn.dart';

/// Who is at a shared [inn]: guests of both partners take turns, so neither
/// fills it alone. No guest is there twice.
List<String> sharedGuests({
  required Inn inn,
  required List<String> own,
  required List<String> partners,
}) {
  // As in the user's own inn, more would stand in each other's way.
  final room = math.min(12, inn.areas.length * 3);
  final guests = <String>{};
  for (var i = 0; i < math.max(own.length, partners.length); i++) {
    if (i < own.length) guests.add(own[i]);
    if (i < partners.length) guests.add(partners[i]);
  }
  return guests.take(room).toList();
}
