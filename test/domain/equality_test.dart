import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/entitlement/entitlements.dart';
import 'package:night_inn/domain/event/seasonal_event.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/quest/quest.dart';
import 'package:night_inn/domain/recording/sound_clip.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';

import 'support.dart';

/// A field missing from `props` would make a changed model look unchanged, and
/// the screen would not update. Each list holds a model, then copies that
/// differ from it in one field.
void main() {
  final t1 = DateTime.utc(2026);
  final t2 = DateTime.utc(2027);
  final day = LocalDate(2026, 1, 1);
  const lobby = AreaId.lobby;

  CoinEntry coin({
    String id = 'a',
    int amount = 1,
    CoinReason reason = CoinReason.night,
    DateTime? at,
  }) => CoinEntry(id: id, amount: amount, reason: reason, at: at ?? t1);

  DailyQuest quest({
    String id = 'a',
    LocalDate? date,
    QuestKind kind = QuestKind.repairDamage,
    int target = 1,
    int reward = 1,
    int progress = 1,
    DateTime? claimedAt,
  }) => DailyQuest(
    id: id,
    date: date ?? day,
    kind: kind,
    target: target,
    reward: reward,
    progress: progress,
    claimedAt: claimedAt,
  );

  SoundClip clip({
    String id = 'a',
    String nightId = 'n',
    SoundKind kind = SoundKind.snoring,
    DateTime? startedAt,
    int seconds = 1,
    String fileName = 'a.m4a',
    String? transcript,
  }) => SoundClip(
    id: id,
    nightId: nightId,
    kind: kind,
    startedAt: startedAt ?? t1,
    length: Duration(seconds: seconds),
    fileName: fileName,
    transcript: transcript,
  );

  Decoration decoration({
    String id = 'a',
    String name = 'a',
    int price = 1,
    Set<AreaId> areas = const {lobby},
    String? packId,
    String? eventId,
  }) => Decoration(
    id: id,
    name: name,
    price: price,
    areas: areas,
    packId: packId,
    eventId: eventId,
  );

  Night night({
    String id = 'a',
    int day = 0,
    List<OpenStretch>? stretches,
    List<NightEvent> events = const [],
  }) => Night(
    id: id,
    plan: plannedNight(day),
    stretches: stretches ?? [OpenStretch(t1)],
    events: events,
  );

  final families = <String, List<Value> Function()>{
    'CoinEntry': () => [
      coin(),
      coin(id: 'b'),
      coin(amount: 2),
      coin(reason: CoinReason.gift),
      coin(at: t2),
    ],
    'DailyQuest': () => [
      quest(),
      quest(id: 'b'),
      quest(date: day.addDays(1)),
      quest(kind: QuestKind.sleepMinutes),
      quest(target: 2),
      quest(reward: 2),
      quest(progress: 0),
      quest(claimedAt: t1),
    ],
    'SoundClip': () => [
      clip(),
      clip(id: 'b'),
      clip(nightId: 'm'),
      clip(kind: SoundKind.sleepTalk),
      clip(startedAt: t2),
      clip(seconds: 2),
      clip(fileName: 'b.m4a'),
      clip(transcript: 'hi'),
    ],
    'Decoration': () => [
      decoration(),
      decoration(id: 'b'),
      decoration(name: 'b'),
      decoration(price: 2),
      decoration(areas: {AreaId.tower}),
      decoration(packId: 'p'),
      decoration(eventId: 'e'),
    ],
    'OwnedDecoration': () => [
      const OwnedDecoration(id: 'a', decorationId: 'a'),
      const OwnedDecoration(id: 'b', decorationId: 'a'),
      const OwnedDecoration(id: 'a', decorationId: 'b'),
      for (final (area, x, y) in [
        (lobby, 0, 0),
        (AreaId.tower, 0, 0),
        (lobby, 1, 0),
        (lobby, 0, 1),
      ])
        OwnedDecoration(
          id: 'a',
          decorationId: 'a',
          placement: Placement(area: area, x: x, y: y),
        ),
    ],
    'Night': () => [
      night(),
      night(id: 'b'),
      night(day: 1),
      night(stretches: [OpenStretch(t2)]),
      night(stretches: [OpenStretch(t1, t2)]),
      night(stretches: [OpenStretch(t1, t2), OpenStretch(t2)]),
      night(events: [BlockedAppOpened(t1)]),
      night(events: [BlockedAppOpened(t2)]),
      night(events: [EmergencyUnlocked(t1)]),
    ],
    'PlannedNight': () => [
      for (final (date, bed, wake, bedOffset, wakeOffset) in [
        (day, 1, 9, 0, 0),
        (day.addDays(1), 1, 9, 0, 0),
        (day, 2, 9, 0, 0),
        (day, 1, 8, 0, 0),
        (day, 1, 9, 1, 0),
        (day, 1, 9, 0, 1),
      ])
        PlannedNight(
          date: date,
          bedtime: DateTime.utc(2026, 1, 2, bed),
          wakeTime: DateTime.utc(2026, 1, 2, wake),
          bedtimeOffset: Duration(hours: bedOffset),
          wakeOffset: Duration(hours: wakeOffset),
        ),
    ],
    'NightScore': () => [
      for (final (punctuality, sleep, calm, slips) in [
        (1, 1, 1, 1),
        (2, 1, 1, 1),
        (1, 2, 1, 1),
        (1, 1, 2, 1),
        (1, 1, 1, 2),
      ])
        NightScore(
          punctuality: punctuality,
          sleep: sleep,
          calm: calm,
          slips: slips,
        ),
    ],
    'Guest': () => [
      for (final (id, name, story, rarity, area, event) in [
        ('a', 'a', 'a', Rarity.common, null, null),
        ('b', 'a', 'a', Rarity.common, null, null),
        ('a', 'b', 'a', Rarity.common, null, null),
        ('a', 'a', 'b', Rarity.common, null, null),
        ('a', 'a', 'a', Rarity.rare, null, null),
        ('a', 'a', 'a', Rarity.common, lobby, null),
        ('a', 'a', 'a', Rarity.common, null, 'e'),
      ])
        Guest(
          id: id,
          name: name,
          story: story,
          rarity: rarity,
          area: area,
          eventId: event,
        ),
    ],
    'Inn': () => [
      newInn(),
      newInn(seed: 8),
      newInn().rename('Other'),
      newInn().unlock(AreaId.garden),
      newInn().levelUp(lobby),
      newInn().hurt(lobby, 1),
      Inn.fresh(id: 'other', name: 'Inn', seed: 7),
    ],
    'SeasonalEvent': () => [
      for (final (id, name, first, last) in [
        ('a', 'a', 1, 5),
        ('b', 'a', 1, 5),
        ('a', 'b', 1, 5),
        ('a', 'a', 2, 5),
        ('a', 'a', 1, 6),
      ])
        SeasonalEvent(
          id: id,
          name: name,
          firstDay: MonthDay(1, first),
          lastDay: MonthDay(1, last),
        ),
    ],
    'Entitlements': () => [
      Entitlements(checkedAt: t1),
      Entitlements(checkedAt: t2),
      Entitlements(checkedAt: t1, packIds: const {'p'}),
      for (final (kind, end) in [
        (PlanKind.trial, t1),
        (PlanKind.yearly, t1),
        (PlanKind.trial, t2),
      ])
        Entitlements(
          checkedAt: t1,
          subscription: Subscription(kind: kind, expiresAt: end),
        ),
    ],
  };

  for (final MapEntry(key: name, value: build) in families.entries) {
    test('every field of $name counts', () {
      expect(build().toSet(), hasLength(build().length));
      // Built twice, so this compares contents and not identity.
      expect(build(), build());
      expect(
        build().map((model) => model.hashCode),
        build().map((model) => model.hashCode),
      );
    });
  }
}
