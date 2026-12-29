import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/features/inn/guests_in_house.dart';

final _today = LocalDate(2026, 12, 28);
final _inn = Inn.fresh(id: 'inn', name: 'Inn', seed: 7);

GuestBook _book(Map<String, int> daysAgo) => GuestBook([
  for (final MapEntry(key: id, value: days) in daysAgo.entries)
    GuestEntry(
      guestId: id,
      firstVisit: _today.addDays(-days),
      lastVisit: _today.addDays(-days),
      visits: 1,
    ),
]);

List<String> _guests(
  GuestBook book, {
  LocalDate? today,
  Inn? inn,
  bool Function(String)? hasArt,
  Iterable<String> arrivals = const [],
}) => guestsInHouse(
  book: book,
  inn: inn ?? _inn,
  today: today ?? _today,
  hasArt: hasArt ?? (_) => true,
  arrivals: arrivals,
);

void main() {
  final regulars = {for (var i = 0; i < 30; i++) 'regular$i': 3 + i};

  test('nobody has come yet', () => expect(_guests(GuestBook()), isEmpty));

  test('the latest arrivals come first', () {
    final guests = _guests(_book({...regulars, 'new1': 0, 'new2': 0}));
    expect(guests.take(2), unorderedEquals(['new1', 'new2']));
    expect(guests, hasLength(6));
  });

  test('guests from friends do not crowd out those of last night', () {
    final sent = {for (var i = 0; i < 30; i++) 'sent$i': 0};
    final book = _book({...regulars, ...sent, 'new1': 0, 'new2': 0});
    for (var day = 0; day < 10; day++) {
      final guests = _guests(
        book,
        today: _today.addDays(day),
        // One came in an earlier night, and nobody has met the other.
        arrivals: ['new1', 'new2', 'regular1', 'gone'],
      );
      expect(guests, hasLength(6));
      expect(guests.take(2), unorderedEquals(['new1', 'new2']));
      expect(guests.skip(2), everyElement(startsWith('sent')));
    }
  });

  test('regulars take turns from day to day but not within a day', () {
    final book = _book({...regulars, 'new': 0});
    expect(_guests(book), _guests(book));
    final met = {
      for (var day = 0; day < 40; day++)
        ..._guests(book, today: _today.addDays(day)),
    };
    expect(met, hasLength(31));
  });

  test('an inn after a long break still has guests', () {
    expect(_guests(_book({'old': 400})), ['old']);
  });

  test('more areas hold more guests, up to a limit', () {
    final book = _book(regulars);
    final full = AreaId.values.fold(_inn, (inn, area) => inn.unlock(area));
    expect(_guests(book, inn: _inn.unlock(AreaId.kitchen)), hasLength(9));
    expect(_guests(book, inn: full), hasLength(12));
  });

  test('leaves out guests without art', () {
    expect(_guests(_book({'a': 0, 'b': 0}), hasArt: (id) => id == 'b'), ['b']);
  });
}
