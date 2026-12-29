import 'dart:convert';

import 'package:night_inn/domain/quest/quest.dart';
import 'package:night_inn/domain/quest/quest_rules.dart';

/// Every quest that a day can bring.
///
/// Ids are saved on phones, so never use one again for another quest.
final class QuestBook {
  new(Iterable<QuestIdea> ideas)
    : ideas = List.unmodifiable(ideas),
      _byId = {for (final idea in ideas) idea.id: idea} {
    if (_byId.length != this.ideas.length) {
      throw const FormatException('Two quests have the same id');
    }
  }

  /// Reads the content file. Throws a [FormatException] that names the quest if
  /// something is wrong with it.
  factory parse(String source) {
    if (jsonDecode(source) case {'quests': final List<Object?> entries}) {
      return QuestBook(entries.map(_parseIdea));
    }
    throw const FormatException('Needs a list of "quests"');
  }

  static const _keys = {'id', 'kind', 'title', 'note', 'target'};

  /// One repair mends a whole room, so a second one may not be possible. The
  /// night comes once, and the target for sleep depends on the bedtimes.
  static const Set<QuestKind> _countable = {
    QuestKind.placeDecoration,
    QuestKind.readGuestStory,
  };

  static QuestIdea _parseIdea(Object? entry) {
    if (entry is Map && !_keys.containsAll(entry.keys)) {
      throw FormatException('Unknown key in quest: $entry');
    }
    if (entry case {
      'id': final String id,
      'kind': final String kindName,
      'title': final String title,
      'note': final String note,
    }) {
      final kind = QuestKind.values.asNameMap()[kindName];
      final target = entry['target'] ?? 1;
      if (kind != null &&
          target is int &&
          target >= 1 &&
          (target == 1 || _countable.contains(kind))) {
        return QuestIdea(
          id: id,
          kind: kind,
          title: title,
          note: note,
          target: target,
        );
      }
    }
    throw FormatException('Not a quest: $entry');
  }

  final List<QuestIdea> ideas;
  final Map<String, QuestIdea> _byId;

  /// What [quest] was made from. Null if this version of the app no longer has
  /// it.
  QuestIdea? ideaOf(DailyQuest quest) => _byId[QuestRules.ideaIdOf(quest)];
}
