import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/guests/guests.dart';

const _wick = {
  'id': 'wick',
  'name': 'Wick',
  'rarity': 'rare',
  'area': 'tower',
  'look': 'A candle',
  'story': 'He sleeps with himself on.',
};

GuestCatalog _parse(List<Object?> guests) =>
    GuestCatalog.parse(jsonEncode({'guests': guests}));

void main() {
  test('reads a guest', () {
    const guest = Guest(
      id: 'wick',
      name: 'Wick',
      story: 'He sleeps with himself on.',
      rarity: Rarity.rare,
      area: AreaId.tower,
    );
    final catalog = _parse([_wick]);

    expect(catalog.guests, [guest]);
    expect(catalog['wick'], const GuestProfile(guest: guest, look: 'A candle'));
    expect(catalog['nobody'], isNull);
  });

  test('a guest without an area comes to any inn', () {
    final catalog = _parse([
      {..._wick}..remove('area'),
    ]);
    expect(catalog['wick']!.guest.area, isNull);
  });

  test('a guest can belong to a seasonal event', () {
    final catalog = _parse([
      {..._wick, 'event': 'harvest'},
    ]);
    expect(catalog['wick']!.guest.eventId, 'harvest');
  });

  group('refuses', () {
    void refuses(String what, Object? guest) => test(what, () {
      expect(
        () => _parse([guest]),
        throwsA(
          isA<FormatException>().having(
            (error) => error.message,
            'message',
            contains('wick'),
          ),
        ),
      );
    });

    for (final key in ['name', 'rarity', 'look', 'story']) {
      refuses('a guest without $key', {..._wick}..remove(key));
    }
    refuses('an unknown rarity', {..._wick, 'rarity': 'shiny'});
    refuses('an unknown area', {..._wick, 'area': 'attic'});
    refuses('a misspelled area', {
      ...{..._wick}..remove('area'),
      'aera': 'basement',
    });
    refuses('a key it does not support', {..._wick, 'eventId': 'halloween'});
    refuses('an event that is not a name', {..._wick, 'event': 3});
    refuses('an area that is not a name', {..._wick, 'area': 3});

    test('the same id twice', () {
      expect(() => _parse([_wick, _wick]), throwsFormatException);
    });

    test('a file without guests', () {
      expect(() => GuestCatalog.parse('[]'), throwsFormatException);
      expect(() => GuestCatalog.parse('{'), throwsFormatException);
    });
  });
}
