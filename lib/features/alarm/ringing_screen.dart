import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:ni_alarm/ni_alarm.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/alarm/alarm_status.dart';
import 'package:night_inn/features/alarm/alarm_strings.dart';
import 'package:night_inn/features/alarm/alarm_time.dart';
import 'package:night_inn/features/alarm/dawn_painter.dart';
import 'package:night_inn/features/alarm/ringing_presenter.dart';
import 'package:night_inn/features/native/native.dart';

/// Stops or snoozes the alarm inside the app. Closes itself when the alarm is
/// over, wherever that happened.
class RingingScreen extends ConsumerWidget {
  const new({super.key});

  void _close(BuildContext context) {
    final router = GoRouter.of(context);
    // Ending the night may have opened the morning in the meantime.
    if (isRingingOnTop(router) && router.canPop()) router.pop();
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(alarmStatusProvider.select((status) => status.value?.phase), (
      _,
      phase,
    ) {
      if (phase == AlarmPhase.none) _close(context);
    });
    final status = ref.watch(alarmStatusProvider).value;
    final alarm = ref.watch(gentleAlarmProvider);
    final isRinging = status?.phase == AlarmPhase.ringing;
    final snoozesLeft = status?.snoozesLeft ?? 0;
    final detail = switch (status?.nextRing) {
      final nextRing? => AlarmStrings.snoozingUntil(
        clockText(context, ref, nextRing),
      ),
      null => AlarmStrings.ringing,
    };
    return PopScope(
      // Going back must not hide the way to stop the music.
      canPop: !isRinging,
      child: Semantics(
        scopesRoute: true,
        namesRoute: true,
        explicitChildNodes: true,
        label: AlarmStrings.title,
        child: CustomPaint(
          painter: DawnPainter(unit: PixelMetrics.unitOf(context) * 2),
          child: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) => ScrollConfiguration(
                behavior: const PixelScrollBehavior(),
                child: SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          maxWidth: PixelMetrics.maxContentWidth,
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(PixelMetrics.gap),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Center(
                                child: PixelIcon(
                                  isRinging ? PixelGlyph.bell : PixelGlyph.moon,
                                  color: NightPalette.action,
                                  scale: 4,
                                ),
                              ),
                              const SizedBox(height: PixelMetrics.gap),
                              const PixelText(
                                AlarmStrings.goodMorning,
                                style: PixelTextStyle.display,
                                textAlign: TextAlign.center,
                              ),
                              Semantics(
                                container: true,
                                liveRegion: true,
                                child: PixelText(
                                  detail,
                                  textAlign: TextAlign.center,
                                ),
                              ),
                              const SizedBox(height: PixelMetrics.gap * 3),
                              if (isRinging && snoozesLeft > 0) ...[
                                PixelButton(
                                  label: AlarmStrings.snooze,
                                  kind: PixelButtonKind.secondary,
                                  onPressed: alarm.snooze,
                                ),
                                const SizedBox(height: PixelMetrics.gapSmall),
                                PixelText(
                                  AlarmStrings.snoozesLeft(snoozesLeft),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: PixelMetrics.gap),
                              ],
                              PixelButton(
                                label: AlarmStrings.stop,
                                onPressed: alarm.stop,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
