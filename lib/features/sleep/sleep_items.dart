import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/settings/settings.dart';
import 'package:night_inn/features/sleep/sleep_format.dart';
import 'package:night_inn/features/sleep/sleep_providers.dart';
import 'package:night_inn/features/sleep/sleep_routes.dart';
import 'package:night_inn/features/sleep/sleep_strings.dart';

const nightHomeAction = HomeAction(
  label: SleepStrings.openInn,
  icon: PixelGlyph.moon,
  location: nightLocation,
  kind: PixelButtonKind.primary,
);

final bedtimesItem = SettingsItem(
  section: SettingsSection.sleep,
  builder: (_) => Consumer(
    builder: (context, ref, _) => PixelListRow(
      title: SleepStrings.bedtimes,
      subtitle: switch (ref.watch(sleepScheduleProvider)) {
        AsyncData(value: null) => SleepStrings.noBedtime,
        AsyncData(:final value?) => switch (value.plans.values.toSet()) {
          final plans when plans.length == 1 => formatPlan(
            context,
            plans.single,
          ),
          _ => SleepStrings.bedtimesDiffer,
        },
        _ => null,
      },
      trailing: const PixelIcon(PixelGlyph.right),
      onTap: () => context.push(bedtimesLocation),
    ),
  ),
);
