import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/features/share/reveal.dart';
import 'package:night_inn/features/share/reveal_stage.dart';

import '../../game/inn/support.dart';
import '../guests/support.dart';

/// The real art, read from the working copy.
Future<RevealArt> loadRevealArt() async => (
  inn: await loadSprites(),
  monsters: await PixelSpriteSheet.load(
    'assets/sprites/monsters.json',
    bundle: DiskAssets(),
  ),
);

final List<RevealGuest> someGuests = [
  for (final (index, guest) in testCatalog.guests.take(3).indexed)
    RevealGuest(id: guest.id, name: guest.name, isNew: index != 1),
];

MonsterAttack attackOn(AreaId area, [int index = 0]) => MonsterAttack(
  nightId: 'night',
  index: index,
  monster: MonsterKind.values[index],
  area: area,
  damage: 10,
);

Reveal revealOf({
  Inn? inn,
  NightGrade grade = NightGrade.wonderful,
  List<RevealGuest>? arrivals,
  List<MonsterAttack> attacks = const [],
  Duration? timeAsleep = const Duration(hours: 7, minutes: 45),
  RevealTalk? talk,
  String? eventId,
}) => Reveal(
  inn: inn ?? fullInn,
  grade: grade,
  arrivals: arrivals ?? someGuests,
  othersInHouse: [
    for (final guest in testCatalog.guests.skip(3).take(4)) guest.id,
  ],
  attacks: attacks,
  eventId: eventId,
  timeAsleep: timeAsleep,
  talk: talk,
);
