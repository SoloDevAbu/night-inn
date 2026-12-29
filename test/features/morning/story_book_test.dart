import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/features/morning/story_book.dart';

import 'support.dart';

void main() {
  final content = File('assets/content/stories/stories.json');
  final book = StoryBook.parse(content.readAsStringSync());

  /// Every story that can be told of such a night.
  Set<String> toldOf(NightGrade grade, {int slips = 0, int streak = 0}) => {
    for (var seed = 0; seed < 500; seed++)
      book.tell(
        statsOf(grade, slips: slips, streak: streak),
        seed: seed,
      ),
  };

  Set<String> written(NightGrade grade, Set<StoryCue?> cues) => {
    for (final story in book.stories)
      if (story.grade == grade && cues.contains(story.cue)) story.text,
  };

  group('the content', () {
    test('has enough for a week of the same grade, and no story twice', () {
      for (final grade in NightGrade.values) {
        expect(written(grade, {null}).length, greaterThanOrEqualTo(7));
      }
      final texts = {for (final story in book.stories) story.text};
      expect(texts, hasLength(book.stories.length));
    });

    test('is short and can be drawn by the pixel fonts', () {
      for (final story in book.stories) {
        expect(story.text.length, inInclusiveRange(80, 320));
        expect(story.text, matches(RegExp(r"^[A-Za-z0-9 .,:;!?'-]+$")));
      }
    });

    test('differs from what the server has ready', () {
      final server = File('supabase/functions/morning_story/stories.ts')
          .readAsStringSync();
      for (final story in book.stories) {
        expect(server.contains(story.text), isFalse, reason: story.text);
      }
    });
  });

  test('tells only what is true of the night', () {
    for (final grade in NightGrade.values) {
      expect(toldOf(grade), written(grade, {null, StoryCue.noMonsters}));
      expect(
        toldOf(grade, slips: 1, streak: 3),
        written(grade, {null, StoryCue.monsters, StoryCue.streak}),
      );
      expect(
        toldOf(grade, slips: 1, streak: 2),
        written(grade, {null, StoryCue.monsters}),
      );
    }
    expect(StoryCue.late.fits(statsOf(.good, minutesLate: 15)), isFalse);
    expect(StoryCue.late.fits(statsOf(.good, minutesLate: 16)), isTrue);
  });

  test('never calls a night quiet when a monster came', () {
    final quiet = RegExp(
      'peaceful|quiet|calm|all was well|not needed|nobody rang|everyone was '
      'resting|nothing went',
      caseSensitive: false,
    );
    for (final grade in [NightGrade.wonderful, NightGrade.good]) {
      for (final text in toldOf(grade, slips: 1, streak: 3)) {
        expect(text, isNot(matches(quiet)));
      }
    }
  });

  test('tells the same night the same story', () {
    final stats = statsOf(NightGrade.good);
    expect(book.tell(stats, seed: 5), book.tell(stats, seed: 5));
  });

  test('repeats nothing until every story was told', () {
    final stats = statsOf(NightGrade.good);
    final all = toldOf(NightGrade.good);
    final told = <String>{};
    for (var i = 0; i < all.length; i++) {
      expect(told.add(book.tell(stats, seed: i, told: told)), isTrue);
    }
    expect(all, contains(book.tell(stats, seed: 0, told: told)));
  });

  test('refuses content that is wrong', () {
    String withStory(Map<String, Object> story) => jsonEncode({
      'stories': [
        for (final grade in NightGrade.values)
          {'grade': grade.name, 'text': 'A story.'},
        story,
      ],
    });
    expect(
      StoryBook.parse(
        withStory({'grade': 'good', 'text': 'Hi', 'when': 'late'}),
      ).stories.last.cue,
      StoryCue.late,
    );
    for (final wrong in [
      '[]',
      '{"stories": []}',
      withStory({'grade': 'great', 'text': 'Hi'}),
      withStory({'grade': 'good'}),
      withStory({'grade': 'good', 'text': 'Hi', 'when': 'snoring'}),
      withStory({'grade': 'good', 'text': 'Hi', 'whem': 'late'}),
    ]) {
      expect(() => StoryBook.parse(wrong), throwsFormatException);
    }
  });
}
