import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/features/inn/guests_in_house.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';

/// The art, which stays loaded because home is always there.
final innSpritesProvider = FutureProvider<InnSprites>(
  (ref) async {
    final sprites = await InnSprites.load();
    ref.onDispose(sprites.dispose);
    return sprites;
  },
  // The files are part of the app, so another try would fail as well.
  retry: (_, _) => null,
);

final innDecorationsProvider = StreamProvider<List<OwnedDecoration>>(
  (ref) => ref.watch(decorationRepositoryProvider).watch(),
);

/// The guests whom the last night brought, see [guestsInHouse].
final lastArrivalsProvider = StreamProvider<List<String>>(
  (ref) => ref.watch(nightRepositoryProvider).watchLastArrivals(),
);

final innGuestBookProvider = StreamProvider<GuestBook>(
  (ref) => ref.watch(guestBookRepositoryProvider).watch(),
);
