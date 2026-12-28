import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/core/seeded_random.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/entitlement/entitlements.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/recording/sound_clip.dart';
import 'package:night_inn/domain/time/local_date.dart';

void main() {
  group('SeededRandom', () {
    test('never changes its numbers', () {
      // Saved nights depend on these. If this fails, fix the generator.
      final random = SeededRandom(42);
      expect(
        [for (var i = 0; i < 5; i++) random.nextInt(1000)],
        [601, 448, 852, 669, 174],
      );
    });

    test('depends on every part of the seed and on their order', () {
      int first(List<int> parts) => SeededRandom.from(parts).nextInt(1 << 30);
      expect(first([1, 2]), first([1, 2]));
      expect({
        first([1, 2]),
        first([2, 1]),
        first([1, 3]),
        first([1]),
        first([1, 2 + (1 << 40)]),
        first([1, -2]),
      }, hasLength(6));
    });

    test('spreads evenly over the range', () {
      final random = SeededRandom(1);
      final counts = List.filled(10, 0);
      for (var i = 0; i < 100000; i++) {
        counts[random.nextInt(10)]++;
      }
      expect(counts, everyElement(inInclusiveRange(9500, 10500)));
    });

    test('reaches its largest range without overflowing', () {
      final random = SeededRandom(1);
      const max = 1 << 31;
      for (var i = 0; i < 1000; i++) {
        expect(random.nextInt(max), inInclusiveRange(0, max - 1));
      }
      expect(() => random.nextInt(max + 1), throwsRangeError);
      expect(() => random.nextInt(0), throwsRangeError);
    });

    test('picks by weight and skips weightless items', () {
      final random = SeededRandom(1);
      final counts = {'a': 0, 'b': 0, 'c': 0};
      for (var i = 0; i < 40000; i++) {
        final pick = random.pickWeighted(
          counts.keys,
          (item) => {'a': 3, 'b': 1, 'c': 0}[item]!,
        )!;
        counts[pick] = counts[pick]! + 1;
      }
      expect(counts['a'], closeTo(30000, 600));
      expect(counts['b'], closeTo(10000, 600));
      expect(counts['c'], 0);
      expect(random.pickWeighted(<String>[], (_) => 1), isNull);
      expect(random.pickWeighted(['a'], (_) => 0), isNull);
    });
  });

  group('Value', () {
    test('compares contents, including collections', () {
      Inn inn(List<AreaId> areas) => Inn(
        id: 'a',
        name: 'b',
        seed: 1,
        areas: [for (final area in areas) Area(area)],
      );
      final one = inn([AreaId.lobby, AreaId.tower]);
      final same = inn([AreaId.tower, AreaId.lobby]);
      expect(one, same);
      expect(one.hashCode, same.hashCode);
      expect(one, isNot(inn([AreaId.lobby])));
      expect(one, isNot(one.hurt(AreaId.tower, 1)));

      final date = LocalDate(2026, 1, 1);
      final book = GuestBook().welcome('x', date);
      expect(book, GuestBook().welcome('x', date));
      expect(book, isNot(book.welcome('x', date)));

      Entitlements packs(Set<String> ids) =>
          Entitlements(checkedAt: DateTime.utc(2026), packIds: ids);
      expect(packs({'a', 'b'}), packs({'b', 'a'}));
      expect(packs({'a', 'b'}).hashCode, packs({'b', 'a'}).hashCode);
      expect(packs({'a'}), isNot(packs({'b'})));
      expect(Wallet(1), isNot(Area(AreaId.lobby)));
    });

    test('collections cannot be changed from outside', () {
      expect(() => GuestBook().entries.clear(), throwsUnsupportedError);
      expect(
        () => Entitlements(checkedAt: DateTime.utc(2026)).packIds.add('a'),
        throwsUnsupportedError,
      );
    });
  });

  group('SoundClip', () {
    SoundClip clip(String fileName) => SoundClip(
      id: 'c',
      nightId: 'n',
      kind: SoundKind.sleepTalk,
      startedAt: DateTime.utc(2026),
      length: const Duration(seconds: 4),
      fileName: fileName,
    );

    test('does not print its transcript', () {
      final talk = clip('c.m4a').withTranscript('secret words');
      expect(talk.transcript, 'secret words');
      expect('$talk', isNot(contains('secret')));
    });

    test('refuses a path, which could point outside its folder', () {
      for (final name in ['../x.db', '/data/x', r'a\b', '', '..', '.']) {
        expect(() => clip(name), throwsArgumentError, reason: name);
      }
    });
  });
}
