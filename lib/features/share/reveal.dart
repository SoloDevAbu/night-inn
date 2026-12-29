import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night_score.dart';

/// Someone who came that night.
final class RevealGuest extends Value {
  const new({required this.id, required this.name, required this.isNew});

  final String id;
  final String name;
  final bool isNew;

  @override
  List<Object?> get props => [id, name, isNew];
}

/// Something the user said in their sleep, and added by hand.
final class RevealTalk extends Value {
  const new({
    required this.words,
    required this.length,
    this.speakerId,
    this.speaker,
  });

  /// Empty if nobody could make it out.
  final String words;
  final Duration length;

  /// The guest who repeats it. Null for the innkeeper.
  final String? speakerId;
  final String? speaker;

  @override
  List<Object?> get props => [words, length, speakerId, speaker];
}

/// Everything that a shared morning shows. Whatever is not in here cannot end
/// up in the file.
final class Reveal extends Value {
  new({
    required this.inn,
    required this.grade,
    Iterable<OwnedDecoration> decorations = const [],
    Iterable<RevealGuest> arrivals = const [],
    Iterable<String> othersInHouse = const [],
    Iterable<MonsterAttack> attacks = const [],
    this.eventId,
    this.timeAsleep,
    this.talk,
  }) : decorations = List.unmodifiable(decorations),
       arrivals = List.unmodifiable(arrivals),
       othersInHouse = List.unmodifiable(othersInHouse),
       attacks = List.unmodifiable(attacks);

  final Inn inn;
  final List<OwnedDecoration> decorations;
  final NightGrade grade;

  /// Who came that night, in order.
  final List<RevealGuest> arrivals;

  /// The ids of those who were there before.
  final List<String> othersInHouse;
  final List<MonsterAttack> attacks;

  /// The seasonal event that the night belongs to.
  final String? eventId;

  /// Null if the user keeps it to themselves.
  final Duration? timeAsleep;
  final RevealTalk? talk;

  Reveal sharing({required bool timeAsleep, RevealTalk? talk}) => Reveal(
    inn: inn,
    decorations: decorations,
    grade: grade,
    arrivals: arrivals,
    othersInHouse: othersInHouse,
    attacks: attacks,
    eventId: eventId,
    timeAsleep: timeAsleep ? this.timeAsleep : null,
    talk: talk,
  );

  @override
  List<Object?> get props => [
    inn,
    decorations,
    grade,
    arrivals,
    othersInHouse,
    attacks,
    eventId,
    timeAsleep,
    talk,
  ];
}
