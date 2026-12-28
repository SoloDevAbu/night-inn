import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ni_alarm/ni_alarm.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/alarm/alarm_choices.dart';
import 'package:night_inn/features/alarm/alarm_keeper.dart';
import 'package:night_inn/features/alarm/alarm_status.dart';
import 'package:night_inn/features/alarm/alarm_strings.dart';
import 'package:night_inn/features/alarm/alarm_time.dart';
import 'package:night_inn/features/alarm/ringing_presenter.dart';

/// One row that says when the alarm rings, or why it cannot. Tapping it opens
/// the alarm settings, or the ringing screen during a snooze.
class AlarmNotice extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(alarmStatusProvider).value;
    final keeper = ref.watch(alarmKeeperProvider);
    final silences = ref.watch(alarmSilencesProvider).value ?? const {};
    final missing = ref.watch(missingAlarmPermissionsProvider).value;
    String at(DateTime instant) => clockText(context, ref, instant);

    Widget row(
      String title, {
      String? detail,
      PixelGlyph icon = PixelGlyph.bell,
      String location = '/alarm',
    }) => PixelListRow(
      title: title,
      subtitle: detail,
      leading: PixelIcon(icon, color: NightPalette.action),
      trailing: const PixelIcon(PixelGlyph.right),
      onTap: () => context.push(location),
    );

    return switch (status) {
      AlarmStatus(phase: AlarmPhase.ringing) => row(
        AlarmStrings.noticeRinging,
        location: ringingLocation,
      ),
      AlarmStatus(phase: AlarmPhase.snoozed, :final nextRing?) => row(
        AlarmStrings.snoozingUntil(at(nextRing)),
        location: ringingLocation,
      ),
      _ when !ref.watch(alarmOnProvider) => row(
        AlarmStrings.noticeOff,
        icon: PixelGlyph.moon,
      ),
      _ when missing?.contains(AlarmPermission.exactAlarms) ?? false => row(
        AlarmStrings.noticeBlocked,
        detail: AlarmStrings.noticeBlockedDetail,
        icon: PixelGlyph.warning,
      ),
      _ when keeper.hasError => row(
        AlarmStrings.noticeFailed,
        detail: AlarmStrings.noticeFailedDetail,
        icon: PixelGlyph.warning,
      ),
      AlarmStatus(phase: AlarmPhase.scheduled, :final nextRing?) => row(
        AlarmStrings.ringsAt(at(nextRing)),
        detail: silences.isEmpty ? null : AlarmStrings.silence(silences.first),
        icon: silences.isEmpty ? PixelGlyph.bell : PixelGlyph.warning,
      ),
      // No night is open, so nothing should be set yet.
      _ when keeper.value == null => row(AlarmStrings.noticeReady),
      AlarmStatus(:final missedAt?) => row(
        AlarmStrings.noticeMissed(at(missedAt)),
        icon: PixelGlyph.warning,
      ),
      AlarmStatus(stoppedAt: _?) => row(
        AlarmStrings.noticeDone,
        icon: PixelGlyph.check,
      ),
      _ => row(
        AlarmStrings.noticeFailed,
        detail: AlarmStrings.noticeFailedDetail,
        icon: PixelGlyph.warning,
      ),
    };
  }
}
