import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/features/economy/economy_providers.dart';
import 'package:night_inn/features/economy/economy_strings.dart';

/// Where the coins came from and went.
class CoinHistoryScreen extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => PixelScreen(
    title: EconomyStrings.history,
    child: switch (ref.watch(coinHistoryProvider)) {
      AsyncValue(value: final entries?) when entries.isEmpty => const Padding(
        padding: EdgeInsets.all(PixelMetrics.gap),
        child: PixelText(EconomyStrings.historyEmpty),
      ),
      AsyncValue(value: final entries?) => PixelListView(
        padding: const EdgeInsets.all(PixelMetrics.gapSmall),
        itemCount: entries.length,
        itemBuilder: (_, index) => _Entry(entries[index]),
      ),
      AsyncValue(hasError: true, isLoading: false) => ListView(
        padding: const EdgeInsets.all(PixelMetrics.gap),
        children: [
          const PixelText(EconomyStrings.failed),
          const SizedBox(height: PixelMetrics.gap),
          PixelButton(
            label: EconomyStrings.tryAgain,
            onPressed: () => ref.invalidate(coinHistoryProvider),
          ),
        ],
      ),
      _ => const Padding(
        padding: EdgeInsets.all(PixelMetrics.gap),
        child: PixelText(EconomyStrings.loading),
      ),
    },
  );
}

class _Entry extends ConsumerWidget {
  const new(this.entry);

  final CoinEntry entry;

  @override
  Widget build(BuildContext context, WidgetRef ref) => MergeSemantics(
    child: PixelListRow(
      title: EconomyStrings.reason(entry.reason),
      subtitle: EconomyStrings.date(
        ref.watch(timeZoneProvider).dateAt(entry.at),
      ),
      trailing: PixelText(
        EconomyStrings.amount(entry.amount),
        style: PixelTextStyle.label,
        color: entry.amount > 0 ? NightPalette.good : NightPalette.text,
      ),
    ),
  );
}
