import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/recording/sound_clip.dart';
import 'package:night_inn/features/attacks/attacks.dart';
import 'package:night_inn/features/events/events.dart';
import 'package:night_inn/features/guests/guests.dart';
import 'package:night_inn/features/inn/inn.dart';
import 'package:night_inn/features/morning/morning.dart';
import 'package:night_inn/features/share/reveal.dart';
import 'package:night_inn/features/share/reveal_stage.dart';
import 'package:night_inn/features/sleep/sleep.dart';

final FutureProvider<RevealArt> revealArtProvider =
    FutureProvider.autoDispose<RevealArt>((ref) async {
      final inn = ref.watch(innSpritesProvider.future);
      final monsters = ref.watch(monsterSheetProvider.future);
      return (inn: await inn, monsters: await monsters);
    }, retry: _never);

/// All that can be shared about a settled night, without what the user said.
/// Null if there is no such night, or it is not settled.
final FutureProviderFamily<Reveal?, String> revealProvider = FutureProvider
    .autoDispose
    .family<Reveal?, String>((ref, nightId) async {
      // All before the first wait, or they would not be watched in between.
      final (night, home, owned, visitors, guests, pictures, events) = (
        ref.watch(nightRecordProvider(nightId).future),
        ref.watch(innProvider.future),
        ref.watch(innDecorationsProvider.future),
        ref.watch(innGuestBookProvider.future),
        ref.watch(guestCatalogProvider.future),
        ref.watch(revealArtProvider.future),
        ref.watch(eventCalendarProvider.future),
      );
      final record = await night;
      final inn = await home;
      final decorations = await owned;
      final book = await visitors;
      final catalog = await guests;
      final art = await pictures;
      final calendar = await events;
      final result = record?.result;
      if (record == null || result == null || inn == null) return null;

      final attacks = await ref
          .read(nightRepositoryProvider)
          .loadAttacks(nightId);
      final date = record.night.plan.date;
      final arrivals = [
        for (final id in result.guestIds)
          if (catalog[id]?.guest case final guest?)
            RevealGuest(
              id: id,
              name: guest.name,
              isNew: book.entries[id]?.firstVisit == date,
            ),
      ];
      final now = ref.read(clockProvider)();
      return Reveal(
        inn: inn,
        decorations: decorations,
        grade: result.grade,
        arrivals: arrivals,
        othersInHouse: [
          for (final id in guestsInHouse(
            book: book,
            inn: inn,
            today: ref.read(timeZoneProvider).dateAt(now),
            hasArt: art.inn.knows,
            arrivals: result.guestIds,
          ))
            if (!result.guestIds.contains(id)) id,
        ],
        attacks: attacks,
        eventId: calendar.on(date)?.id,
        timeAsleep: record.night.timeAsleep,
      );
    }, retry: _never);

/// Who repeats a clip, the same as on the morning screen. Null for the
/// innkeeper.
final FutureProviderFamily<Guest? Function(SoundClip), String> speakerProvider =
    FutureProvider.autoDispose.family<Guest? Function(SoundClip), String>((
      ref,
      nightId,
    ) async {
      final (night, guests, visitors) = (
        ref.watch(nightRecordProvider(nightId).future),
        ref.watch(guestCatalogProvider.future),
        ref.watch(innGuestBookProvider.future),
      );
      final record = await night;
      final catalog = await guests;
      final book = await visitors;
      if (record == null) return (_) => null;
      final listeners = listenersOf(
        record,
        catalog: catalog.guests,
        book: book,
      );
      return (SoundClip clip) => speakerOf(clip, listeners);
    }, retry: _never);

/// The files are part of the app, so another try would fail as well.
Duration? _never(int count, Object error) => null;
