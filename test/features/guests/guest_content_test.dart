import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/guests/guests.dart';

import 'support.dart';

/// Checks what is written about the guests, not the code that shows it.
void main() {
  final catalog = testCatalog;
  final guests = catalog.guests.toList();
  final startingAreas = {null, AreaId.lobby, AreaId.bedrooms};

  test('at least 60 guests can come at any time of the year', () {
    expect(
      guests.where((guest) => guest.eventId == null).length,
      greaterThanOrEqualTo(60),
    );
  });

  test('there are fewer guests of every rarer kind', () {
    final counts = [
      for (final rarity in Rarity.values)
        guests.where((guest) => guest.rarity == rarity).length,
    ];
    for (var i = 1; i < counts.length; i++) {
      expect(counts[i], inExclusiveRange(0, counts[i - 1]), reason: '$counts');
    }
  });

  test('a new inn can already attract every rarity', () {
    expect({
      for (final guest in guests)
        if (startingAreas.contains(guest.area)) guest.rarity,
    }, Rarity.values.toSet());
  });

  test('every area that can be opened brings new guests', () {
    expect({
      for (final guest in guests) ?guest.area,
    }, AreaId.values.toSet().difference(startingAreas));
  });

  test('each content file is in order of rarity', () {
    for (final seasonal in [false, true]) {
      final order = [
        for (final guest in guests)
          if ((guest.eventId != null) == seasonal) guest.rarity.index,
      ];
      expect(order, [...order]..sort());
    }
  });

  test('names, looks and stories are all different', () {
    expect({for (final guest in guests) guest.name}, hasLength(guests.length));
    expect({for (final guest in guests) guest.story}, hasLength(guests.length));
    expect({
      for (final profile in catalog.profiles) profile.look,
    }, hasLength(guests.length));
  });

  testWidgets('every guest has been drawn', (tester) async {
    final sheet = (await tester.runAsync(
      () => PixelSpriteSheet.load('assets/sprites/guests.json'),
    ))!;
    addTearDown(sheet.dispose);
    expect(
      sheet.sprites.keys,
      containsAll([
        for (final guest in guests)
          for (final pose in ['idle', 'walk', 'sleep']) '${guest.id}_$pose',
      ]),
    );
  });

  for (final GuestProfile(:guest, :look) in catalog.profiles) {
    test('${guest.id} is written well', () {
      // Names files and sprites, and is part of an address in the app.
      expect(guest.id, matches(RegExp(r'^[a-z][a-z0-9]*(_[a-z0-9]+)*$')));
      expect(guest.name.length, inInclusiveRange(3, 30));
      // A longer word would be broken in two on a tile of the guest book.
      for (final word in guest.name.split(RegExp('[ -]'))) {
        expect(word.length, lessThanOrEqualTo(11));
      }
      expect(guest.story.length, inInclusiveRange(60, 160));
      expect(guest.story, matches(RegExp(r'[.!?]$')));
      // Read out as the description of a picture, so not a full sentence.
      expect(look, matches(RegExp(r'^[A-Z].*[a-z]$')));
      for (final text in [guest.name, guest.story, look]) {
        // Both pixel fonts have all of these characters.
        expect(text, matches(RegExp(r'^[\x20-\x7E]+$')));
        expect(text, isNot(contains('  ')));
        expect(text.trim(), text);
      }
    });
  }
}
