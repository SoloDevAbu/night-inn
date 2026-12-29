import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/features/guests/guest_catalog.dart';

/// Where the app's own files are read from. Tests replace it.
final guestAssetsProvider = Provider<AssetBundle>((_) => rootBundle);

/// Everyone who may visit the inn, also those who only come to a festival.
final guestCatalogProvider = FutureProvider<GuestCatalog>((ref) async {
  final assets = ref.watch(guestAssetsProvider);
  return GuestCatalog([
    for (final folder in ['guests', 'events'])
      ...GuestCatalog.parse(
        await assets.loadString('assets/content/$folder/guests.json'),
      ).profiles,
  ]);
}, retry: _never);

/// Everyone the user has met.
final StreamProvider<GuestBook> guestBookProvider =
    StreamProvider.autoDispose<GuestBook>(
      (ref) => ref.watch(guestBookRepositoryProvider).watch(),
      retry: _never,
    );

/// The pictures of the guests, kept in memory while a screen shows them.
final FutureProvider<PixelSpriteSheet> guestSheetProvider =
    FutureProvider.autoDispose<PixelSpriteSheet>((ref) async {
      var unused = false;
      PixelSpriteSheet? sheet;
      ref.onDispose(() {
        unused = true;
        sheet?.dispose();
      });
      final loaded = await PixelSpriteSheet.load(
        'assets/sprites/guests.json',
        bundle: ref.watch(guestAssetsProvider),
      );
      // The user can leave before the picture has loaded.
      if (unused) {
        loaded.dispose();
      } else {
        sheet = loaded;
      }
      return loaded;
    }, retry: _never);

/// The screens offer a button to try again instead.
Duration? _never(int count, Object error) => null;
