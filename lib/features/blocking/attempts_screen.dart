import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:ni_blocking/ni_blocking.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/blocking/attempt_log.dart';
import 'package:night_inn/features/blocking/blocking_strings.dart';

class AttemptsScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final log = ref.watch(attemptLogProvider);
    final nights = log.value ?? const <LoggedNight>[];
    return PixelScreen(
      title: BlockingStrings.attempts,
      child: ListView(
        padding: const EdgeInsets.all(PixelMetrics.gapSmall),
        children: [
          const Padding(
            padding: EdgeInsets.all(PixelMetrics.gapSmall),
            child: PixelText(
              BlockingStrings.attemptsPrivate,
              color: NightPalette.textMuted,
            ),
          ),
          for (final night in nights)
            Padding(
              padding: const EdgeInsets.only(bottom: PixelMetrics.gap),
              child: _NightPanel(night),
            ),
          if (nights.isNotEmpty)
            PixelButton(
              label: BlockingStrings.clear,
              kind: PixelButtonKind.danger,
              onPressed: () => _clear(context, ref),
            )
          else ...[
            Padding(
              padding: const EdgeInsets.all(PixelMetrics.gapSmall),
              child: PixelText(switch (log) {
                AsyncError() => BlockingStrings.attemptsFailed,
                AsyncData() => BlockingStrings.noAttempts,
                _ => BlockingStrings.loadingAttempts,
              }),
            ),
            if (log is AsyncError)
              PixelButton(
                label: BlockingStrings.retry,
                onPressed: () => ref.invalidate(attemptLogProvider),
              ),
          ],
        ],
      ),
    );
  }

  Future<void> _clear(BuildContext context, WidgetRef ref) async {
    final confirmed = await showPixelConfirm(
      context: context,
      title: BlockingStrings.clearTitle,
      message: BlockingStrings.clearMessage,
      confirmLabel: BlockingStrings.clearConfirm,
      isDanger: true,
    );
    if (!confirmed || !context.mounted) return;
    try {
      await ref.read(attemptLogProvider.notifier).clear();
    } on Exception {
      if (!context.mounted) return;
      showPixelToast(
        context,
        BlockingStrings.clearFailed,
        icon: PixelGlyph.warning,
      );
    }
  }
}

class _NightPanel extends StatelessWidget {
  const new(this.night);

  final LoggedNight night;

  @override
  Widget build(BuildContext context) {
    final is24Hour = MediaQuery.alwaysUse24HourFormatOf(context);
    return PixelPanel(
      title: BlockingStrings.date(night.date),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (index, entry) in night.entries.indexed) ...[
            if (index > 0) const PixelDivider(),
            PixelListRow(
              title: switch (entry.kind) {
                BlockingEventKind.emergencyUnlock => BlockingStrings.unlocked,
                BlockingEventKind.interrupted => BlockingStrings.interrupted,
                BlockingEventKind.attempt || BlockingEventKind.finished =>
                  entry.appName ?? BlockingStrings.goneApp,
              },
              subtitle: BlockingStrings.time(
                entry.localTime.hour,
                entry.localTime.minute,
                is24Hour: is24Hour,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
