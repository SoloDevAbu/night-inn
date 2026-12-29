import 'package:collection/collection.dart';
import 'package:drift/drift.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/db/converters.dart';
import 'package:night_inn/data/db/tables/night_tables.dart';
import 'package:night_inn/data/night/night_result.dart';
import 'package:night_inn/data/streak/streak_repository.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';

final class NightRepository {
  const new(this._db);

  final AppDatabase _db;

  /// Saves [night], which has just opened, and returns the night that is open
  /// now. That can be another one, so that no night is ever paid twice:
  ///
  /// - If a night is open already, such as after a double tap, returns it.
  /// - If the same night was closed too soon, reopens it with its old plan,
  ///   even if the schedule has changed since.
  ///
  /// Either is discarded instead if it is from a wrong clock. Throws if the
  /// same night is settled, which `SleepSchedule.currentOrNext` never offers.
  Future<Night> open(Night night) => _db.transaction(() async {
    final streak = await StreakRepository(_db).load();
    if (streak.lastNight case final last?
        when _isSameNight(last, night.plan) &&
            !last.isFromWrongClock(night.openedAt)) {
      throw StateError('The night is already settled');
    }
    // First, because no other night can be reopened while one is open.
    if (await loadOpen() case final current?) {
      if (!current.isFromWrongClock(night.openedAt)) return current;
      await discard(current.id);
    }
    for (final earlier in await loadUnsettled()) {
      if (!_isSameNight(earlier.plan, night.plan)) continue;
      if (earlier.isFromWrongClock(night.openedAt)) {
        await discard(earlier.id);
      } else {
        return await change(earlier.id, (it) => it.reopen(night.openedAt));
      }
    }
    await _db
        .into(_db.nights)
        .insert(
          NightsCompanion.insert(
            id: night.id,
            date: night.plan.date,
            bedtime: night.plan.bedtime,
            wakeTime: night.plan.wakeTime,
            bedtimeOffset: night.plan.bedtimeOffset,
            wakeOffset: night.plan.wakeOffset,
          ),
        );
    await _insertParts(night);
    return night;
  });

  /// Changes the saved night, such as by adding an event, and returns it as it
  /// is afterwards. Return null from [change] to leave it alone.
  ///
  /// Works on the latest saved version, so two changes at the same time cannot
  /// undo each other.
  Future<Night> change(String id, Night? Function(Night night) change) =>
      _db.transaction(() async {
        final record = await load(id);
        if (record == null) throw StateError('There is no such night');
        final changed = change(record.night);
        if (changed == null || changed == record.night) return record.night;
        if (record.result != null) {
          throw StateError('The night is already settled');
        }
        if (changed.id != id || changed.plan != record.night.plan) {
          throw ArgumentError('Must stay the same night', 'change');
        }
        if (changed.isOpen) {
          final open = await loadOpen();
          if (open != null && open.id != id) {
            throw StateError('Another night is open');
          }
        }
        await (_db.delete(
          _db.openStretches,
        )..where((row) => row.nightId.equals(id))).go();
        await (_db.delete(
          _db.nightEvents,
        )..where((row) => row.nightId.equals(id))).go();
        await _insertParts(changed);
        return changed;
      });

  /// Removes a night that was opened under a wrong clock. See
  /// [Night.isFromWrongClock]. Its recordings stay until the user deletes them.
  Future<void> discard(String id) => _db.transaction(() async {
    final record = await load(id);
    if (record?.result != null) {
      throw StateError('The night is already settled');
    }
    await (_db.delete(_db.nights)..where((row) => row.id.equals(id))).go();
  });

  Future<NightRecord?> load(String id) async {
    final records = await _load(
      _db.select(_db.nights)..where((row) => row.id.equals(id)),
    );
    return records.singleOrNull;
  }

  /// The night that is under way, if any.
  Future<Night?> loadOpen() async {
    final openIds = _db.selectOnly(_db.openStretches)
      ..addColumns([_db.openStretches.nightId])
      ..where(_db.openStretches.closedAt.isNull());
    final records = await _load(
      _db.select(_db.nights)
        ..where((row) => row.id.isInQuery(openIds))
        ..orderBy([(row) => OrderingTerm.desc(row.bedtime)])
        ..limit(1),
    );
    return records.singleOrNull?.night;
  }

  Stream<Night?> watchOpen() =>
      _db.watchTables([_db.nights, ..._parts], loadOpen);

  /// Nights that have not been settled, in the order to settle them.
  Future<List<Night>> loadUnsettled() async {
    final settledIds = _db.selectOnly(_db.nightResults)
      ..addColumns([_db.nightResults.nightId]);
    final records = await _load(
      _db.select(_db.nights)
        ..where((row) => row.id.isNotInQuery(settledIds))
        ..orderBy([(row) => OrderingTerm.asc(row.wakeTime)]),
    );
    return [for (final record in records) record.night];
  }

  /// The last settled night that was over before [plan] was.
  Future<PlannedNight?> loadSettledBefore(PlannedNight plan) async {
    final settledIds = _db.selectOnly(_db.nightResults)
      ..addColumns([_db.nightResults.nightId]);
    final records = await _load(
      _db.select(_db.nights)
        ..where(
          (row) =>
              row.id.isInQuery(settledIds) &
              row.wakeTime.isSmallerThanValue(
                const UtcConverter().toSql(plan.wakeTime),
              ),
        )
        ..orderBy([(row) => OrderingTerm.desc(row.wakeTime)])
        ..limit(1),
    );
    return records.singleOrNull?.night.plan;
  }

  /// The nights from [first] to [last], both included, oldest first.
  Future<List<NightRecord>> loadHistory(LocalDate first, LocalDate last) =>
      _load(
        _db.select(_db.nights)
          ..where((row) => row.date.isBetweenValues(first.toString(), '$last'))
          ..orderBy([(row) => OrderingTerm.asc(row.bedtime)]),
      );

  Stream<List<NightRecord>> watchHistory(LocalDate first, LocalDate last) =>
      _db.watchTables([
        _db.nights,
        ..._parts,
        _db.nightResults,
        _db.arrivals,
      ], () => loadHistory(first, last));

  /// The monsters that came during a night, in order.
  Future<List<MonsterAttack>> loadAttacks(String nightId) async {
    final rows =
        await (_db.select(_db.monsterAttacks)
              ..where((row) => row.nightId.equals(nightId))
              ..orderBy([(row) => OrderingTerm.asc(row.position)]))
            .get();
    return [
      for (final row in rows)
        MonsterAttack(
          nightId: row.nightId,
          index: row.position,
          monster: row.monster,
          area: row.area,
          damage: row.damage,
        ),
    ];
  }

  Stream<List<MonsterAttack>> watchAttacks(String nightId) =>
      _db.watchTables([_db.monsterAttacks], () => loadAttacks(nightId));

  /// The guests of the last night that brought any, in the order they came.
  Stream<List<String>> watchLastArrivals() =>
      _db.watchTables([_db.arrivals, _db.nights], () async {
        final rows =
            await (_db.select(_db.arrivals).join([
                    innerJoin(
                      _db.nights,
                      _db.nights.id.equalsExp(_db.arrivals.nightId),
                    ),
                  ])
                  ..orderBy([
                    OrderingTerm.desc(_db.nights.wakeTime),
                    OrderingTerm.asc(_db.arrivals.position),
                  ])
                  // More than ever arrive in one night.
                  ..limit(10))
                .map((row) => row.readTable(_db.arrivals))
                .get();
        return [
          for (final row in rows)
            if (row.nightId == rows.first.nightId) row.guestId,
        ];
      });

  /// The planned wake time of the last night that brought guests.
  Stream<DateTime?> watchLastArrivalMorning() =>
      _db.watchTables([_db.arrivals, _db.nights], () async {
        final query =
            _db.select(_db.nights).join([
                innerJoin(
                  _db.arrivals,
                  _db.arrivals.nightId.equalsExp(_db.nights.id),
                ),
              ])
              ..orderBy([OrderingTerm.desc(_db.nights.wakeTime)])
              ..limit(1);
        final row = await query.getSingleOrNull();
        return row?.readTable(_db.nights).wakeTime;
      });

  List<TableInfo<Table, Object?>> get _parts => [
    _db.openStretches,
    _db.nightEvents,
  ];

  /// Whether two plans are for the same night, perhaps with a schedule that was
  /// changed in between. The date alone is not enough, because it comes twice
  /// after a flight west.
  static bool _isSameNight(PlannedNight a, PlannedNight b) =>
      a.date == b.date &&
      a.bedtime.isBefore(b.wakeTime) &&
      b.bedtime.isBefore(a.wakeTime);

  Future<void> _insertParts(Night night) => _db.batch((batch) {
    batch
      ..insertAll(_db.openStretches, [
        for (final (position, stretch) in night.stretches.indexed)
          OpenStretchesCompanion.insert(
            nightId: night.id,
            position: position,
            openedAt: stretch.from,
            closedAt: Value(stretch.to),
          ),
      ])
      ..insertAll(_db.nightEvents, [
        for (final (position, (kind, at)) in [
          for (final event in night.events)
            ...switch (event) {
              BlockedAppOpened(:final at) => [
                (NightEventKind.blockedAppOpened, at),
              ],
              EmergencyUnlocked(:final at) => [
                (NightEventKind.emergencyUnlocked, at),
              ],
              AppsUsed(:final at, :final until) => [
                (NightEventKind.appsOpened, at),
                (NightEventKind.appsClosed, until),
              ],
            },
        ].indexed)
          NightEventsCompanion.insert(
            nightId: night.id,
            position: position,
            kind: kind,
            at: at,
          ),
      ]);
  });

  Future<List<NightRecord>> _load(Selectable<NightRow> query) =>
      _db.transaction(() async {
        final rows = await query.get();
        final ids = [for (final row in rows) row.id];
        final stretches =
            await (_db.select(_db.openStretches)
                  ..where((row) => row.nightId.isIn(ids))
                  ..orderBy([(row) => OrderingTerm.asc(row.position)]))
                .get();
        final events =
            await (_db.select(_db.nightEvents)
                  ..where((row) => row.nightId.isIn(ids))
                  ..orderBy([(row) => OrderingTerm.asc(row.position)]))
                .get();
        final results = await (_db.select(
          _db.nightResults,
        )..where((row) => row.nightId.isIn(ids))).get();
        final arrivals =
            await (_db.select(_db.arrivals)
                  ..where((row) => row.nightId.isIn(ids))
                  ..orderBy([(row) => OrderingTerm.asc(row.position)]))
                .get();

        final stretchesOf = stretches.groupListsBy((row) => row.nightId);
        final eventsOf = events.groupListsBy((row) => row.nightId);
        final arrivalsOf = arrivals.groupListsBy((row) => row.nightId);
        final resultOf = {for (final row in results) row.nightId: row};
        return [
          for (final row in rows)
            NightRecord(
              _night(row, stretchesOf[row.id]!, eventsOf[row.id] ?? const []),
              switch (resultOf[row.id]) {
                null => null,
                final result => _result(result, arrivalsOf[row.id] ?? const []),
              },
            ),
        ];
      });
}

Night _night(
  NightRow row,
  List<OpenStretchRow> stretches,
  List<NightEventRow> events,
) => Night(
  id: row.id,
  plan: PlannedNight(
    date: row.date,
    bedtime: row.bedtime,
    wakeTime: row.wakeTime,
    bedtimeOffset: row.bedtimeOffset,
    wakeOffset: row.wakeOffset,
  ),
  stretches: [
    for (final stretch in stretches)
      OpenStretch(stretch.openedAt, stretch.closedAt),
  ],
  events: [
    for (final (index, event) in events.indexed)
      ?switch (event.kind) {
        NightEventKind.blockedAppOpened => BlockedAppOpened(event.at),
        NightEventKind.emergencyUnlocked => EmergencyUnlocked(event.at),
        NightEventKind.appsOpened => AppsUsed(event.at, events[index + 1].at),
        NightEventKind.appsClosed => null,
      },
  ],
);

NightResult _result(NightResultRow row, List<ArrivalRow> arrivals) =>
    NightResult(
      score: NightScore(
        punctuality: row.punctuality,
        sleep: row.sleep,
        calm: row.calm,
        slips: row.slips,
      ),
      guestIds: [for (final arrival in arrivals) arrival.guestId],
      total: row.total,
      grade: row.grade,
      coins: row.coins,
      settledAt: row.settledAt,
    );
