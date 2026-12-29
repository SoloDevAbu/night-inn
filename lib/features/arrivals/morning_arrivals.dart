import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/night/night_result.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/features/arrivals/arrivals_strings.dart';
import 'package:night_inn/features/arrivals/night_settler.dart';
import 'package:night_inn/features/guests/guests.dart';
import 'package:night_inn/features/sleep/sleep.dart';

/// The part of the morning that says who came and what the night paid.
Widget arrivalsMorningPart(NightRecord record) => MorningArrivals(record);

class MorningArrivals extends StatelessWidget {
  const new(this.record, {super.key});

  final NightRecord record;

  @override
  Widget build(BuildContext context) => PixelPanel(
    title: ArrivalsStrings.title,
    child: switch (record.result) {
      null => _Waiting(record.night),
      final result => _Arrivals(record.night, result),
    },
  );
}

/// Shown until the night is settled, usually for less than a moment.
class _Waiting extends ConsumerWidget {
  const new(this.night);

  final Night night;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(nightSettlerProvider) == Settling.failed) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            container: true,
            liveRegion: true,
            child: const PixelText(ArrivalsStrings.failed),
          ),
          const SizedBox(height: PixelMetrics.gap),
          PixelButton(
            label: ArrivalsStrings.tryAgain,
            onPressed: ref.read(nightSettlerProvider.notifier).settle,
          ),
        ],
      );
    }
    // Someone whose alarm followed them east is up long before the plan ends.
    if (!night.canSettle(ref.watch(clockProvider)())) {
      final opensAt = night.plan.wakeTime.subtract(Night.earlyWake);
      return PixelText(
        ArrivalsStrings.opensAt(
          formatInstant(
            context,
            opensAt,
            ref.watch(timeZoneProvider).offsetAt(opensAt),
          ),
        ),
      );
    }
    return const PixelText(ArrivalsStrings.soon);
  }
}

class _Arrivals extends ConsumerWidget {
  const new(this.night, this.result);

  final Night night;
  final NightResult result;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final NightResult(:guestIds, :coins) = result;
    // Every night that counts pays something.
    if (coins == 0) return const PixelText(ArrivalsStrings.notCounted);

    final catalog = ref.watch(guestCatalogProvider);
    final guests = [for (final id in guestIds) ?catalog.value?[id]?.guest];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (guestIds.isEmpty)
          const PixelText(ArrivalsStrings.nobody)
        else if (guests.length < guestIds.length && !catalog.isLoading)
          PixelText(ArrivalsStrings.arrived(guestIds.length)),
        for (final guest in guests)
          PixelListRow(
            leading: switch (ref.watch(guestSheetProvider).value) {
              final sheet? => PixelSnap(
                child: GuestPortrait(sheet: sheet, guest: guest, met: true),
              ),
              null => null,
            },
            title: guest.name,
            subtitle: switch (ref
                .watch(guestBookProvider)
                .value
                ?.entries[guest.id]) {
              final entry? => ArrivalsStrings.guest(
                GuestsStrings.rarity(guest.rarity),
                isNew: entry.firstVisit == night.plan.date,
              ),
              // Not loaded yet, or a restored book that does not know them.
              null => GuestsStrings.rarity(guest.rarity),
            },
            trailing: const PixelIcon(PixelGlyph.right),
            onTap: () => context.push(guestLocation(guest.id)),
          ),
        const SizedBox(height: PixelMetrics.gapSmall),
        const PixelDivider(),
        const SizedBox(height: PixelMetrics.gap),
        MergeSemantics(
          child: Row(
            children: [
              const PixelIcon(PixelGlyph.coin, color: NightPalette.lamp),
              const SizedBox(width: PixelMetrics.gapSmall),
              Expanded(
                child: PixelText(
                  ArrivalsStrings.coins(coins),
                  style: PixelTextStyle.label,
                  color: NightPalette.lamp,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
