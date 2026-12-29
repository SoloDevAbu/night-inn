import 'package:drift/drift.dart';
import 'package:night_inn/data/db/converters.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night_score.dart';

@DataClassName('NightRow')
@TableIndex(name: 'nights_by_date', columns: {#date})
class Nights extends Table {
  TextColumn get id => text()();
  TextColumn get date => text().map(const LocalDateConverter())();
  IntColumn get bedtime => integer().map(const UtcConverter())();
  IntColumn get wakeTime => integer().map(const UtcConverter())();
  IntColumn get bedtimeOffset => integer().map(const DurationConverter())();
  IntColumn get wakeOffset => integer().map(const DurationConverter())();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get isStrict => true;
}

/// When the inn was open during a night.
@DataClassName('OpenStretchRow')
class OpenStretches extends Table {
  TextColumn get nightId =>
      text().references(Nights, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  IntColumn get openedAt => integer().map(const UtcConverter())();

  /// Null while the inn is still open.
  IntColumn get closedAt => integer().map(const UtcConverter()).nullable()();

  @override
  Set<Column> get primaryKey => {nightId, position};

  @override
  bool get isStrict => true;
}

/// Stored by name, so do not rename.
enum NightEventKind {
  blockedAppOpened,
  emergencyUnlocked,

  /// An `AppsUsed` takes two rows: this one, and [appsClosed] right after it.
  appsOpened,
  appsClosed,
}

/// Never add the name of an app here. See `NightEvent`.
@DataClassName('NightEventRow')
class NightEvents extends Table {
  TextColumn get nightId =>
      text().references(Nights, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  TextColumn get kind => textEnum<NightEventKind>()();
  IntColumn get at => integer().map(const UtcConverter())();

  @override
  Set<Column> get primaryKey => {nightId, position};

  @override
  bool get isStrict => true;
}

@DataClassName('MonsterAttackRow')
class MonsterAttacks extends Table {
  TextColumn get nightId =>
      text().references(Nights, #id, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  TextColumn get monster => textEnum<MonsterKind>()();
  TextColumn get area => textEnum<AreaId>()();
  IntColumn get damage => integer()();

  @override
  Set<Column> get primaryKey => {nightId, position};

  @override
  bool get isStrict => true;
}

/// A night that is over and done. The primary key is what makes a night pay
/// only once.
@DataClassName('NightResultRow')
class NightResults extends Table {
  TextColumn get nightId =>
      text().references(Nights, #id, onDelete: KeyAction.cascade)();
  IntColumn get punctuality => integer()();
  IntColumn get sleep => integer()();
  IntColumn get calm => integer()();
  IntColumn get slips => integer()();

  /// As they were on that morning. They cannot be worked out again later,
  /// because balancing the game changes how the parts add up.
  IntColumn get total => integer()();
  TextColumn get grade => textEnum<NightGrade>()();
  IntColumn get coins => integer()();
  IntColumn get settledAt => integer().map(const UtcConverter())();

  @override
  Set<Column> get primaryKey => {nightId};

  @override
  bool get isStrict => true;
}

/// Who arrived on the morning after a night.
@DataClassName('ArrivalRow')
class Arrivals extends Table {
  TextColumn get nightId =>
      text().references(NightResults, #nightId, onDelete: KeyAction.cascade)();
  IntColumn get position => integer()();
  TextColumn get guestId => text()();

  @override
  Set<Column> get primaryKey => {nightId, position};

  @override
  bool get isStrict => true;
}
