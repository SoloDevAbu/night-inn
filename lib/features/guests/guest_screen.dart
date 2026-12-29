import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/features/events/events.dart';
import 'package:night_inn/features/guests/guest_catalog.dart';
import 'package:night_inn/features/guests/guest_loader.dart';
import 'package:night_inn/features/guests/guest_portrait.dart';
import 'package:night_inn/features/guests/guests_strings.dart';

/// One page of the guest book. It keeps the name and story of a guest secret
/// until the user has met them.
class GuestScreen extends StatelessWidget {
  const new({required this.id, super.key});

  final String id;

  @override
  Widget build(BuildContext context) => PixelScreen(
    title: GuestsStrings.title,
    child: GuestLoader(
      builder: (_, catalog, book, sheet) => switch (catalog[id]) {
        final profile? => _Page(
          profile: profile,
          entry: book.entries[id],
          sheet: sheet,
        ),
        null => const Padding(
          padding: EdgeInsets.all(PixelMetrics.gap),
          child: PixelText(GuestsStrings.noSuchGuest),
        ),
      },
    ),
  );
}

class _Page extends StatelessWidget {
  const new({required this.profile, required this.entry, required this.sheet});

  final GuestProfile profile;
  final GuestEntry? entry;
  final PixelSpriteSheet sheet;

  @override
  Widget build(BuildContext context) {
    final GuestProfile(:guest, :look) = profile;
    final entry = this.entry;
    return ListView(
      padding: const EdgeInsets.all(PixelMetrics.gapSmall),
      children: [
        PixelPanel(
          child: Column(
            children: [
              Semantics(
                container: true,
                child: PixelSnap(
                  child: GuestPortrait(
                    sheet: sheet,
                    guest: guest,
                    met: entry != null,
                    scale: 3,
                    semanticLabel: entry == null
                        ? GuestsStrings.unknownLook
                        : look,
                  ),
                ),
              ),
              const SizedBox(height: PixelMetrics.gap),
              Semantics(
                container: true,
                header: true,
                child: PixelText(
                  entry == null ? GuestsStrings.unknownTitle : guest.name,
                  style: PixelTextStyle.title,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: PixelMetrics.gapSmall),
              Semantics(
                container: true,
                child: Wrap(
                  spacing: PixelMetrics.gapSmall,
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    RarityStars(guest.rarity),
                    PixelText(
                      GuestsStrings.rarity(guest.rarity),
                      color: NightPalette.textMuted,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: PixelMetrics.gapSmall),
        PixelPanel(
          child: entry == null ? _Hint(guest) : PixelText(guest.story),
        ),
        if (entry != null) ...[
          const SizedBox(height: PixelMetrics.gapSmall),
          _Visits(entry),
        ],
      ],
    );
  }
}

/// How to meet a guest who has not come yet.
class _Hint extends ConsumerWidget {
  const new(this.guest);

  final Guest guest;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final area = guest.area;
    final inn = ref.watch(innProvider);
    // Loads in a moment. Saying anything now would be a guess.
    if (inn.value == null && !inn.hasError) return const PixelText('');
    // If the inn cannot be read, the general advice still holds.
    final closed = area != null && inn.value?.isOpen(area) == false;
    if (closed) return PixelText(GuestsStrings.needsArea(area));
    if (guest.eventId case final id?) {
      final calendar = ref.watch(eventCalendarProvider);
      if (calendar.value?[id] case final festival?) {
        return PixelText(GuestsStrings.comesTo(festival.event));
      }
      if (!calendar.hasError) return const PixelText('');
    }
    return PixelText(GuestsStrings.howToMeet(guest.rarity));
  }
}

class _Visits extends StatelessWidget {
  const new(this.entry);

  final GuestEntry entry;

  @override
  Widget build(BuildContext context) => PixelPanel(
    child: Column(
      children: [
        for (final (index, (label, value)) in [
          (GuestsStrings.visits, '${entry.visits}'),
          (GuestsStrings.firstVisit, GuestsStrings.date(entry.firstVisit)),
          (GuestsStrings.lastVisit, GuestsStrings.date(entry.lastVisit)),
        ].indexed) ...[
          if (index > 0) const PixelDivider(),
          MergeSemantics(
            child: PixelListRow(title: label, value: PixelText(value)),
          ),
        ],
      ],
    ),
  );
}
