import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/design/design.dart';

/// The picture of the innkeeper, kept in memory while a screen shows it.
final FutureProvider<PixelSpriteSheet> staffSheetProvider =
    FutureProvider.autoDispose<PixelSpriteSheet>(
      (ref) async {
        var unused = false;
        PixelSpriteSheet? sheet;
        ref.onDispose(() {
          unused = true;
          sheet?.dispose();
        });
        final loaded = await PixelSpriteSheet.load('assets/sprites/staff.json');
        // The user can leave before the picture has loaded.
        if (unused) {
          loaded.dispose();
        } else {
          sheet = loaded;
        }
        return loaded;
      },
      // The file is part of the app, so another try would fail as well.
      retry: (_, _) => null,
    );

/// The innkeeper, next to what they say. Nothing until the picture is loaded.
class InnkeeperPortrait extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      switch (ref.watch(staffSheetProvider).value) {
        final sheet? => PixelSnap(
          child: PixelSprite(sheet: sheet, name: 'innkeeper_idle'),
        ),
        null => const SizedBox(),
      };
}
