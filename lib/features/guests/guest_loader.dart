import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/features/guests/guest_catalog.dart';
import 'package:night_inn/features/guests/guest_providers.dart';
import 'package:night_inn/features/guests/guests_strings.dart';

/// Waits for everything that a page of the guest book needs.
class GuestLoader extends ConsumerWidget {
  const new({required this.builder, super.key});

  final Widget Function(
    BuildContext context,
    GuestCatalog catalog,
    GuestBook book,
    PixelSpriteSheet sheet,
  )
  builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(guestCatalogProvider);
    final book = ref.watch(guestBookProvider);
    final sheet = ref.watch(guestSheetProvider);
    if ((catalog.value, book.value, sheet.value) case (
      final catalog?,
      final book?,
      final sheet?,
    )) {
      return builder(context, catalog, book, sheet);
    }
    // While it tries again, a provider still remembers its last error.
    final parts = [catalog, book, sheet];
    if (!parts.any((part) => part.hasError && !part.isLoading)) {
      return const Padding(
        padding: EdgeInsets.all(PixelMetrics.gap),
        child: PixelText(GuestsStrings.loading),
      );
    }
    return ListView(
      padding: const EdgeInsets.all(PixelMetrics.gap),
      children: [
        Semantics(
          container: true,
          liveRegion: true,
          child: const PixelText(GuestsStrings.failed),
        ),
        const SizedBox(height: PixelMetrics.gap),
        PixelButton(
          label: GuestsStrings.tryAgain,
          onPressed: () {
            if (catalog.hasError) ref.invalidate(guestCatalogProvider);
            if (book.hasError) ref.invalidate(guestBookProvider);
            if (sheet.hasError) ref.invalidate(guestSheetProvider);
          },
        ),
      ],
    );
  }
}
