import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/quest/quest.dart';
import 'package:night_inn/features/quests/quest_book.dart';

import 'support.dart';

/// Checks what is written about the quests, and how the file is read.
void main() {
  final ideas = readQuestBook().ideas;

  test('there are several quests of every kind that anyone can do', () {
    for (final kind in QuestKind.values) {
      expect(
        ideas.where((idea) => idea.kind == kind && idea.target == 1).length,
        greaterThanOrEqualTo(3),
        reason: kind.name,
      );
    }
  });

  test('titles and notes are all different', () {
    expect({for (final idea in ideas) idea.title}, hasLength(ideas.length));
    expect({for (final idea in ideas) idea.note}, hasLength(ideas.length));
  });

  for (final idea in ideas) {
    test('${idea.id} is written well', () {
      expect(idea.id, matches(RegExp(r'^[a-z][a-z0-9]*(_[a-z0-9]+)*$')));
      expect(idea.title.length, inInclusiveRange(5, 28));
      expect(idea.note.length, inInclusiveRange(40, 140));
      expect(idea.note, matches(RegExp(r'[.!?]$')));
      // The pixel font has no other characters.
      expect('${idea.title}${idea.note}', matches(RegExp(r'^[ -~]+$')));
      expect(idea.target, lessThanOrEqualTo(3));
    });
  }

  group('refuses', () {
    String quest(String fields) =>
        '{"quests": [{"id": "a", "title": "T", "note": "N", $fields}]}';

    test('nothing that is right', () {
      final book = QuestBook.parse(
        quest('"kind": "readGuestStory", "target": 2'),
      );
      expect(book.ideas.single.target, 2);
    });

    for (final (name, source) in [
      ('a file without quests', '{}'),
      ('an unknown kind', quest('"kind": "stayUp"')),
      ('an unknown key', quest('"kind": "repairDamage", "coins": 5')),
      ('a target of zero', quest('"kind": "readGuestStory", "target": 0')),
      ('two repairs', quest('"kind": "repairDamage", "target": 2')),
      ('its own sleep time', quest('"kind": "sleepMinutes", "target": 600')),
    ]) {
      test(name, () {
        expect(() => QuestBook.parse(source), throwsFormatException);
      });
    }

    test('the same id twice', () {
      expect(
        () => QuestBook([ideas.first, ideas.first]),
        throwsFormatException,
      );
    });
  });
}
