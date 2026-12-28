import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/design/design.dart';

/// What clocks here show at [instant], in the phone's 12 or 24 hour style.
String clockText(BuildContext context, WidgetRef ref, DateTime instant) {
  final local = instant.add(ref.watch(timeZoneProvider).offsetAt(instant));
  final minute = '${local.minute}'.padLeft(2, '0');
  if (MediaQuery.alwaysUse24HourFormatOf(context)) {
    return '${local.hour}:$minute';
  }
  final hour = (local.hour + 11) % 12 + 1;
  final period = local.hour < 12 ? DesignStrings.am : DesignStrings.pm;
  return '$hour:$minute $period';
}
