import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/time/local_date.dart';

/// From most to least common. Stored by name, so do not rename.
enum Rarity { common, uncommon, rare, epic, legendary }

/// A guest as written in the content files. Every guest is one of a kind.
final class Guest extends Value {
  const new({
    required this.id,
    required this.name,
    required this.story,
    required this.rarity,
    this.area,
    this.eventId,
  });

  final String id;
  final String name;
  final String story;
  final Rarity rarity;

  /// Comes only once this area is open. Null for guests who need none.
  final AreaId? area;

  /// Comes only during this seasonal event. Null for all-year guests.
  final String? eventId;

  @override
  List<Object?> get props => [id, name, story, rarity, area, eventId];
}

/// What the inn remembers about a guest who has visited.
final class GuestEntry extends Value {
  new({
    required this.guestId,
    required this.firstVisit,
    required this.lastVisit,
    required this.visits,
  }) {
    if (visits < 1) throw ArgumentError.value(visits, 'visits');
    if (lastVisit < firstVisit) throw ArgumentError.value(lastVisit);
  }

  final String guestId;
  final LocalDate firstVisit;
  final LocalDate lastVisit;
  final int visits;

  @override
  List<Object?> get props => [guestId, firstVisit, lastVisit, visits];
}

/// Everyone the user has met. Guests never die, so there is deliberately no way
/// to take one out.
final class GuestBook extends Value {
  new([Iterable<GuestEntry> entries = const []])
    : entries = Map.unmodifiable({
        for (final entry in entries) entry.guestId: entry,
      });

  /// By guest id.
  final Map<String, GuestEntry> entries;

  bool hasMet(String guestId) => entries.containsKey(guestId);

  GuestBook welcome(String guestId, LocalDate date) {
    final known = entries[guestId];
    return GuestBook([
      ...entries.values,
      if (known == null)
        GuestEntry(
          guestId: guestId,
          firstVisit: date,
          lastVisit: date,
          visits: 1,
        )
      else
        GuestEntry(
          guestId: guestId,
          // The date can go back after a flight west or a clock change.
          firstVisit: date < known.firstVisit ? date : known.firstVisit,
          lastVisit: date > known.lastVisit ? date : known.lastVisit,
          visits: known.visits + 1,
        ),
    ]);
  }

  @override
  List<Object?> get props => [entries];
}
