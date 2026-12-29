import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/features/events/events.dart';

import '../economy/support.dart';
import '../guests/support.dart';
import 'support.dart';

void main() {
  group('the festivals', () {
    final festivals = testCalendar.festivals;
    final ids = {for (final festival in festivals) festival.id};

    test('are found by the app', () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final container = ProviderContainer();
      addTearDown(container.dispose);
      expect(
        (await container.read(eventCalendarProvider.future)).festivals,
        festivals,
      );
    });

    test('never overlap, not even in a leap year', () {
      for (
        var day = LocalDate(2027, 1, 1);
        day < LocalDate(2029, 1, 1);
        day = day.addDays(1)
      ) {
        final active = festivals.where((f) => f.event.isActiveOn(day));
        expect(active.length, lessThanOrEqualTo(1), reason: '$day');
      }
    });

    test('last at least a week, and leave most of the year quiet', () {
      var busy = 0;
      for (final festival in festivals) {
        final days = [
          for (var i = 0; i < 365; i++)
            if (festival.event.isActiveOn(LocalDate(2027, 1, 1).addDays(i))) i,
        ].length;
        expect(days, inInclusiveRange(7, 31), reason: festival.id);
        busy += days;
      }
      expect(busy, lessThan(180));
    });

    test('each bring guests whom any inn can meet, and decorations', () {
      final decorations = readCatalog();
      for (final festival in festivals) {
        final guests = [
          for (final guest in testCatalog.guests)
            if (guest.eventId == festival.id) guest,
        ];
        expect(guests, hasLength(3), reason: festival.id);
        expect(guests.map((guest) => guest.area), everyElement(isNull));
        expect(guests.map((guest) => guest.rarity), [
          Rarity.uncommon,
          Rarity.rare,
          Rarity.epic,
        ]);
        expect(decorations.inEvent(festival.id), hasLength(3));
      }
    });

    test('are the only ones that guests and decorations name', () {
      expect({for (final guest in testCatalog.guests) ?guest.eventId}, ids);
      expect({
        for (final item in readCatalog().items) ?item.decoration.eventId,
      }, ids);
    });

    test('are written well', () {
      for (final festival in festivals) {
        expect(festival.id, matches(RegExp(r'^[a-z]+(_[a-z]+)*$')));
        expect(festival.name.length, inInclusiveRange(5, 20));
        expect(festival.story, matches(RegExp(r'^[\x20-\x7E]{60,160}$')));
        expect(festival.story, endsWith('.'));
      }
    });
  });

  test('knows what is on, by date', () {
    expect(testCalendar.on(LocalDate(2026, 12, 14)), isNull);
    expect(testCalendar.on(LocalDate(2026, 12, 15))?.id, 'long_night_fair');
    expect(testCalendar.idsOn(LocalDate(2027, 1, 6)), {'long_night_fair'});
    expect(testCalendar.idsOn(LocalDate(2027, 1, 7)), isEmpty);
    expect(testCalendar['blossom_moon']?.name, 'Blossom Moon');
    expect(testCalendar['easter'], isNull);
  });

  test('lists what comes next, across New Year', () {
    List<(String, int)> after(LocalDate date) => [
      for (final (:festival, :days) in testCalendar.after(date))
        (festival.id, days),
    ];
    final autumn = after(LocalDate(2026, 11, 3));
    expect(autumn, hasLength(6));
    expect(autumn.first, ('long_night_fair', 42));
    expect(autumn[1], ('secret_admirers', 97));
    // What is on is not still to come.
    final winter = after(LocalDate(2026, 12, 28));
    expect(winter, hasLength(5));
    expect(winter.first, ('secret_admirers', 42));
    expect(after(LocalDate(2027, 2, 7)).first, ('secret_admirers', 1));
  });

  group('parse', () {
    Map<String, Object?> fair() => {
      'id': 'fair',
      'name': 'Fair',
      'firstDay': '12-20',
      'lastDay': '01-06',
      'story': 'It is on.',
    };
    EventCalendar parse(List<Object?> events) =>
        EventCalendar.parse(jsonEncode({'events': events}));

    test('names what is wrong', () {
      expect(parse([fair()]).festivals.single.name, 'Fair');
      for (final (key, value) in <(String, Object?)>[
        ('id', null),
        ('name', 3),
        ('story', null),
        ('firstDay', '20 Dec'),
        ('firstDay', '13-01'),
        ('lastDay', '02-30'),
        ('lastDay', '02-29'),
        ('lastDay', '1-6'),
      ]) {
        expect(
          () => parse([fair()..[key] = value]),
          throwsFormatException,
          reason: '$key $value',
        );
      }
      expect(() => parse([fair(), fair()]), throwsFormatException);
      expect(() => EventCalendar.parse('[]'), throwsFormatException);
    });
  });
}
