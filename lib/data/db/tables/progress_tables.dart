import 'package:drift/drift.dart';
import 'package:night_inn/data/db/converters.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/quest/quest.dart';

/// Every coin earned or spent. The wallet is the sum, so the two can never
/// disagree.
@DataClassName('CoinEntryRow')
class CoinEntries extends Table {
  TextColumn get id => text()();
  IntColumn get amount => integer()();
  TextColumn get reason => textEnum<CoinReason>()();
  IntColumn get at => integer().map(const UtcConverter())();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get isStrict => true;
}

/// One row, or none before the first night.
@DataClassName('StreakRow')
class Streaks extends Table {
  IntColumn get id => integer()();
  IntColumn get current => integer()();
  IntColumn get best => integer()();
  IntColumn get candles => integer()();

  /// The last night that was counted. A copy, because that night may have been
  /// skipped without the inn ever opening.
  TextColumn get lastDate =>
      text().map(const LocalDateConverter()).nullable()();
  IntColumn get lastBedtime => integer().map(const UtcConverter()).nullable()();
  IntColumn get lastWakeTime =>
      integer().map(const UtcConverter()).nullable()();
  IntColumn get lastBedtimeOffset =>
      integer().map(const DurationConverter()).nullable()();
  IntColumn get lastWakeOffset =>
      integer().map(const DurationConverter()).nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => ['CHECK (id = 1)'];

  @override
  bool get isStrict => true;
}

/// Every guest the user has met.
@DataClassName('GuestEntryRow')
class GuestEntries extends Table {
  TextColumn get guestId => text()();
  TextColumn get firstVisit => text().map(const LocalDateConverter())();
  TextColumn get lastVisit => text().map(const LocalDateConverter())();
  IntColumn get visits => integer()();

  @override
  Set<Column> get primaryKey => {guestId};

  @override
  bool get isStrict => true;
}

@DataClassName('DailyQuestRow')
@TableIndex(name: 'daily_quests_by_date', columns: {#date})
class DailyQuests extends Table {
  TextColumn get id => text()();
  TextColumn get date => text().map(const LocalDateConverter())();
  TextColumn get kind => textEnum<QuestKind>()();
  IntColumn get target => integer()();
  IntColumn get reward => integer()();
  IntColumn get progress => integer()();
  IntColumn get claimedAt => integer().map(const UtcConverter()).nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get isStrict => true;
}
