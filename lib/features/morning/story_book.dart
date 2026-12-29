import 'dart:convert';

import 'package:night_inn/domain/balance/balance.dart';
import 'package:night_inn/domain/core/seeded_random.dart';
import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/features/morning/sleep_stats.dart';

/// What must be true of a night for a story that mentions it.
enum StoryCue {
  /// Several good nights in a row, with this one.
  streak,
  late,
  monsters,
  noMonsters;

  bool fits(SleepStats stats) => switch (this) {
    streak => stats.streak >= 3,
    late => stats.minutesLate > Balance.onTimeGrace.inMinutes,
    monsters => stats.slips > 0,
    noMonsters => stats.slips == 0,
  };
}

/// A story that was written in advance.
final class PrewrittenStory extends Value {
  const new({required this.grade, required this.text, this.cue});

  final NightGrade grade;
  final String text;

  /// Null if the story claims nothing but the grade.
  final StoryCue? cue;

  @override
  List<Object?> get props => [grade, text, cue];
}

/// The stories that the innkeeper knows by heart, for mornings without a
/// connection.
final class StoryBook {
  /// Needs a story without a cue for every grade, so that there is always one.
  new(Iterable<PrewrittenStory> stories)
    : stories = List.unmodifiable(stories) {
    for (final grade in NightGrade.values) {
      if (!this.stories.any((it) => it.grade == grade && it.cue == null)) {
        throw FormatException('No story for every ${grade.name} night');
      }
    }
  }

  /// Reads the content file. Throws a [FormatException] if something is wrong
  /// with it.
  factory parse(String source) {
    if (jsonDecode(source) case {'stories': final List<Object?> entries}) {
      return StoryBook(entries.map(_parseStory));
    }
    throw const FormatException('Needs a list of "stories"');
  }

  static const _keys = {'grade', 'when', 'text'};

  static PrewrittenStory _parseStory(Object? entry) {
    // A misspelled "when" would tell of monsters that never came.
    if (entry is Map && !_keys.containsAll(entry.keys)) {
      throw FormatException('Unknown key in story: $entry');
    }
    if (entry case {
      'grade': final String gradeName,
      'text': final String text,
    }) {
      final grade = NightGrade.values.asNameMap()[gradeName];
      final cueName = entry['when'];
      final cue = StoryCue.values.asNameMap()[cueName];
      if (grade != null && (cueName == null || cue != null)) {
        return PrewrittenStory(grade: grade, text: text, cue: cue);
      }
    }
    throw FormatException('Not a story: $entry');
  }

  /// A story about something that happened comes up this many times as often.
  static const _newsWeight = 3;

  final List<PrewrittenStory> stories;

  /// Picks a story that is true for the night. The same night always gets the
  /// same one, unless it is among those that were [told] lately.
  String tell(
    SleepStats stats, {
    required int seed,
    Set<String> told = const {},
  }) {
    final fitting = [
      for (final story in stories)
        if (story.grade == stats.grade && (story.cue?.fits(stats) ?? true))
          story,
    ];
    final fresh = fitting.where((story) => !told.contains(story.text));
    return SeededRandom.from([seed])
        .pickWeighted(
          fresh.isEmpty ? fitting : fresh,
          (story) => switch (story.cue) {
            null || StoryCue.noMonsters => 1,
            StoryCue.streak ||
            StoryCue.late ||
            StoryCue.monsters => _newsWeight,
          },
        )!
        .text;
  }
}
