import 'package:drift/drift.dart';
import 'package:night_inn/domain/inn/inn.dart';

/// Holds the user's own inn only. Shared inns belong to the server.
@DataClassName('InnRow')
class Inns extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get seed => integer()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get isStrict => true;
}

/// The open areas. One that is missing is still locked.
@DataClassName('AreaRow')
class Areas extends Table {
  TextColumn get innId => text().references(Inns, #id)();
  TextColumn get area => textEnum<AreaId>()();
  IntColumn get level => integer()();
  IntColumn get damage => integer()();

  @override
  Set<Column> get primaryKey => {innId, area};

  @override
  bool get isStrict => true;
}

@DataClassName('OwnedDecorationRow')
class OwnedDecorations extends Table {
  TextColumn get id => text()();
  TextColumn get decorationId => text()();

  /// These three are null while it is in storage.
  TextColumn get area => textEnum<AreaId>().nullable()();
  IntColumn get x => integer().nullable()();
  IntColumn get y => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'CHECK ((area IS NULL) = (x IS NULL) AND (area IS NULL) = (y IS NULL))',
  ];

  @override
  bool get isStrict => true;
}
