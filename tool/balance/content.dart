import 'dart:convert';
import 'dart:io';

import 'package:night_inn/domain/event/seasonal_event.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/quest/quest.dart';
import 'package:night_inn/domain/quest/quest_rules.dart';

/// What the game really holds, read from the content files. The app's own
/// parsers check these files. They need Flutter, and this does not.
final class Content {
  new _({
    required this.guests,
    required this.events,
    required this.decorationPrices,
    required this.quests,
  });

  factory load() {
    List<Map<String, Object?>> read(String path, String list) {
      final file = File('assets/content/$path.json').readAsStringSync();
      final content = jsonDecode(file) as Map<String, Object?>;
      return (content[list]! as List<Object?>).cast();
    }

    Guest guest(Map<String, Object?> json) => Guest(
      id: json['id']! as String,
      name: json['name']! as String,
      story: json['story']! as String,
      rarity: Rarity.values.byName(json['rarity']! as String),
      area: AreaId.values.asNameMap()[json['area']],
      eventId: json['event'] as String?,
    );
    MonthDay day(Object? text) {
      final [month, day] = (text! as String).split('-').map(int.parse).toList();
      return MonthDay(month, day);
    }

    return Content._(
      guests: [
        ...read('guests/guests', 'guests').map(guest),
        ...read('events/guests', 'guests').map(guest),
      ],
      events: [
        for (final event in read('events/events', 'events'))
          SeasonalEvent(
            id: event['id']! as String,
            name: event['name']! as String,
            firstDay: day(event['firstDay']),
            lastDay: day(event['lastDay']),
          ),
      ],
      decorationPrices: [
        for (final item in read('items/decorations', 'decorations'))
          if (item['pack'] == null) item['price']! as int,
      ]..sort(),
      quests: [
        for (final idea in read('quests/quests', 'quests'))
          QuestIdea(
            id: idea['id']! as String,
            kind: QuestKind.values.byName(idea['kind']! as String),
            title: idea['title']! as String,
            note: idea['note']! as String,
            target: idea['target'] as int? ?? 1,
          ),
      ],
    );
  }

  final List<Guest> guests;
  final List<SeasonalEvent> events;

  /// Of the pieces that are sold for coins all year, cheapest first.
  final List<int> decorationPrices;
  final List<QuestIdea> quests;

  late final int yearRoundGuests = guests
      .where((guest) => guest.eventId == null)
      .length;
}
