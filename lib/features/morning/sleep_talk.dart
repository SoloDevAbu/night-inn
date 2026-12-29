import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:night_inn/data/night/night_result.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/core/seeded_random.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/recording/sound_clip.dart';

/// What the user said during a night, in order. Follows the database, so a clip
/// that is deleted goes away and a text appears once it is written.
final StreamProviderFamily<List<SoundClip>, String> sleepTalkProvider =
    StreamProvider.autoDispose.family<List<SoundClip>, String>(
      (ref, nightId) => ref
          .watch(recordingRepositoryProvider)
          .watchNight(nightId)
          .map(
            (clips) => [
              for (final clip in clips)
                if (clip.kind == SoundKind.sleepTalk) clip,
            ],
          ),
    );

/// Who may have overheard the user: the guests who arrived that night, or else
/// those who had been there before. Empty if there were none.
List<Guest> listenersOf(
  NightRecord record, {
  required Iterable<Guest> catalog,
  required GuestBook book,
}) {
  final arrived = record.result?.guestIds ?? const [];
  final guests = [
    for (final guest in catalog)
      if (arrived.contains(guest.id)) guest,
  ];
  if (guests.isNotEmpty) return guests;
  final date = record.night.plan.date;
  return [
    for (final guest in catalog)
      // Not those who came later, or an old night would change who speaks.
      if (book.entries[guest.id] case final entry?
          when entry.firstVisit <= date)
        guest,
  ];
}

/// The one of [listeners] who repeats [clip]. Depends on nothing but the two,
/// so deleting another clip changes nothing. Null if there are none.
Guest? speakerOf(SoundClip clip, List<Guest> listeners) => listeners.isEmpty
    ? null
    : listeners[SeededRandom.from([clip.startedAt.millisecondsSinceEpoch])
          .nextInt(listeners.length)];
