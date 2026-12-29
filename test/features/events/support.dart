import 'dart:io';

import 'package:night_inn/features/events/events.dart';

/// The real festivals.
final testCalendar = EventCalendar.parse(
  File('assets/content/events/events.json').readAsStringSync(),
);
