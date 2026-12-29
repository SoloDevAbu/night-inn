import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/events/events.dart';
import 'package:night_inn/features/guests/guest_providers.dart';
import 'package:night_inn/features/guests/guest_tile.dart';
import 'package:night_inn/features/guests/guests_strings.dart';

/// Tells the festival screen who comes to [festival].
Widget guestsFestivalPart(Festival festival) => _FestivalGuests(festival);

class _FestivalGuests extends ConsumerWidget {
  const new(this.festival);

  final Festival festival;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(guestCatalogProvider).value;
    final book = ref.watch(guestBookProvider).value;
    final sheet = ref.watch(guestSheetProvider).value;
    // The app reports every provider that fails, and the guest book offers to
    // try again.
    if (catalog == null || book == null || sheet == null) {
      return const SizedBox();
    }
    final guests = [
      for (final guest in catalog.guests)
        if (guest.eventId == festival.id) guest,
    ];
    final met = guests.where((guest) => book.hasMet(guest.id)).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          container: true,
          header: true,
          child: PixelText(
            GuestsStrings.festivalGuests(met, guests.length),
            style: PixelTextStyle.label,
          ),
        ),
        LayoutBuilder(
          builder: (context, constraints) {
            final columns = guestColumns(context, constraints.maxWidth);
            return Column(
              children: [
                for (var start = 0; start < guests.length; start += columns)
                  Padding(
                    padding: const EdgeInsets.only(top: PixelMetrics.gapSmall),
                    child: GuestTileRow(
                      columns: columns,
                      tiles: [
                        for (final guest in guests.skip(start).take(columns))
                          GuestTile(
                            guest: guest,
                            met: book.hasMet(guest.id),
                            sheet: sheet,
                          ),
                      ],
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}
