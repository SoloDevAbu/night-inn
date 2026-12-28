import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/streak/streak.dart';
import 'package:night_inn/domain/time/local_date.dart';

/// The parts of a backup, as the `saves` table names them.
///
/// The server also knows `quests`, which stays unused: a quest is over after a
/// day, its reward is in the wallet, and its progress can be minutes of sleep.
enum SaveTopic {
  inn('inn'),
  decorations('decorations'),
  guestBook('guest_book'),
  streak('streak'),

  /// Last, so that a purchase never counts as paid before it is saved.
  wallet('wallet');

  new(this.id);

  final String id;
}

/// The part of the game that goes into the backup.
///
/// Every field that leaves the phone is written out by name in here. Leave out
/// anything that says when or how somebody slept, what was recorded, and which
/// apps are blocked. The coin history and the date of the last night are
/// missing for that reason.
final class SavedGame extends Value {
  new({
    required this.inn,
    required Iterable<OwnedDecoration> decorations,
    required this.book,
    required this.wallet,
    required Streak streak,
  }) : decorations = List.unmodifiable(decorations),
       // Without its last night, which holds the times of going to bed.
       streak = Streak(
         current: streak.current,
         best: streak.best,
         candles: streak.candles,
       );

  /// Reads a backup. Throws a [FormatException] if this version of the app
  /// cannot read it.
  factory fromPayloads(Map<SaveTopic, Map<String, Object?>> payloads) {
    for (final payload in payloads.values) {
      if (payload['version'] case final int version when version <= _version) {
        continue;
      }
      throw const FormatException('From a newer version of the app');
    }
    List<Map<String, Object?>> list(SaveTopic topic, String field) => [
      for (final item in payloads[topic]?[field] as List<Object?>? ?? const [])
        item! as Map<String, Object?>,
    ];
    try {
      final inn = payloads[SaveTopic.inn];
      final streak = payloads[SaveTopic.streak];
      return SavedGame(
        inn: Inn(
          id: inn!['id']! as String,
          name: inn['name']! as String,
          seed: inn['seed']! as int,
          areas: [
            for (final area in list(SaveTopic.inn, 'areas'))
              Area(
                AreaId.values.byName(area['id']! as String),
                level: area['level']! as int,
                damage: area['damage']! as int,
              ),
          ],
        ),
        decorations: [
          for (final item in list(SaveTopic.decorations, 'decorations'))
            OwnedDecoration(
              id: item['id']! as String,
              decorationId: item['decoration_id']! as String,
              placement: item['area'] == null
                  ? null
                  : Placement(
                      area: AreaId.values.byName(item['area']! as String),
                      x: item['x']! as int,
                      y: item['y']! as int,
                    ),
            ),
        ],
        book: GuestBook([
          for (final guest in list(SaveTopic.guestBook, 'guests'))
            GuestEntry(
              guestId: guest['id']! as String,
              firstVisit: LocalDate.parse(guest['first_visit']! as String),
              lastVisit: LocalDate.parse(guest['last_visit']! as String),
              visits: guest['visits']! as int,
            ),
        ]),
        wallet: Wallet(payloads[SaveTopic.wallet]?['coins'] as int? ?? 0),
        streak: Streak(
          current: streak?['current'] as int? ?? 0,
          best: streak?['best'] as int? ?? 0,
          candles: streak?['candles'] as int? ?? 0,
        ),
      );
      // Whatever is wrong with it came from outside the app, so it is no bug.
      // ignore: avoid_catching_errors
    } on TypeError {
      throw const FormatException('A field is missing');
      // The models check their own values, and a wrong one is no bug either.
      // ignore: avoid_catching_errors
    } on ArgumentError {
      throw const FormatException('A value is out of range');
    }
  }

  /// Raise it when an older app would misread the backup.
  static const _version = 1;

  final Inn inn;
  final List<OwnedDecoration> decorations;
  final GuestBook book;
  final Wallet wallet;
  final Streak streak;

  /// The private backup.
  Map<SaveTopic, Map<String, Object?>> toPayloads() => {
    SaveTopic.inn: {
      'version': _version,
      'id': inn.id,
      'name': cleanName(inn.name),
      'seed': inn.seed,
      'areas': _areas,
    },
    SaveTopic.decorations: {
      'version': _version,
      'decorations': [
        for (final item in decorations)
          {
            'id': item.id,
            'decoration_id': item.decorationId,
            if (item.placement case Placement(
              :final area,
              :final x,
              :final y,
            )) ...{
              'area': area.name,
              'x': x,
              'y': y,
            },
          },
      ],
    },
    SaveTopic.guestBook: {
      'version': _version,
      'guests': [
        for (final entry in _guests)
          {
            'id': entry.guestId,
            'first_visit': '${entry.firstVisit}',
            'last_visit': '${entry.lastVisit}',
            'visits': entry.visits,
          },
      ],
    },
    SaveTopic.streak: {
      'version': _version,
      'current': streak.current,
      'best': streak.best,
      'candles': streak.candles,
    },
    SaveTopic.wallet: {'version': _version, 'coins': wallet.coins},
  };

  /// What friends see when they visit. The `inns` table refuses any other form.
  Map<String, Object?> toInn() => {
    'name': cleanName(inn.name),
    'areas': _areas,
    'decorations': [
      for (final item in decorations)
        if (item.placement case Placement(:final area, :final x, :final y))
          {
            'decoration_id': item.decorationId,
            'area': area.name,
            'x': x,
            'y': y,
          },
    ],
    'guests': [
      for (final entry in ([
        ..._guests,
      ]..sort((a, b) => b.lastVisit.compareTo(a.lastVisit))).take(_visible))
        entry.guestId,
    ],
  };

  /// As many as fit in the scene.
  static const _visible = 12;

  List<Map<String, Object?>> get _areas => [
    for (final area in inn.areas.values)
      {'id': area.id.name, 'level': area.level, 'damage': area.damage},
  ];

  /// Sorted, so that the same book always gives the same payload.
  List<GuestEntry> get _guests =>
      [...book.entries.values]..sort((a, b) => a.guestId.compareTo(b.guestId));

  @override
  List<Object?> get props => [inn, decorations, book, wallet, streak];
}

/// Makes a name that the server accepts, by the rules of its `display_name`.
String cleanName(String name) {
  final shown = String.fromCharCodes(
    [
      for (final rune in name.replaceAll(_invisible, '').runes)
        // Half of a character that was cut in two.
        if (rune < 0xD800 || rune > 0xDFFF) rune,
    ].take(200),
  ).trim();
  return _visible.hasMatch(shown) ? shown : 'Night Inn';
}

final _invisible = RegExp(
  r'[\u0000-\u001f\u007f-\u009f\u00ad\u061c\u180e\u200b\u200e\u200f'
  r'\u2028-\u202e\u2060-\u206f\ufeff]',
);

final _visible = RegExp(
  r'[^\s\u00a0\u1680\u2000-\u200d\u202f\u205f\u2800\u3000\u3164\ufe00-\ufe0f]',
);
