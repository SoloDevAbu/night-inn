import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/alarm/alarm_choices.dart';
import 'package:night_inn/features/alarm/alarm_screen.dart';
import 'package:night_inn/features/alarm/alarm_strings.dart';
import 'package:night_inn/features/alarm/ringing_screen.dart';
import 'package:night_inn/features/settings/settings.dart';

final alarmRoute = GoRoute(
  path: 'alarm',
  builder: (_, _) => const AlarmScreen(),
);

/// Opened by the ringing presenter.
final ringingRoute = GoRoute(
  path: 'ringing',
  builder: (_, _) => const RingingScreen(),
);

final alarmItem = SettingsItem(
  section: SettingsSection.sleep,
  builder: (context) => Consumer(
    builder: (_, ref, _) => PixelListRow(
      title: AlarmStrings.title,
      subtitle: ref.watch(alarmOnProvider) ? AlarmStrings.on : AlarmStrings.off,
      trailing: const PixelIcon(PixelGlyph.right),
      onTap: () => context.push('/alarm'),
    ),
  ),
);
