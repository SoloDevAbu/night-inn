import 'package:drift/drift.dart';
import 'package:night_inn/data/db/converters.dart';

/// Changes that still have to reach the server.
@DataClassName('OutboxRow')
class OutboxEntries extends Table {
  /// Grows and is never used again, so it gives the order. An entry that was
  /// replaced while it was being sent has a new id.
  IntColumn get id => integer().autoIncrement()();
  TextColumn get topic => text()();
  TextColumn get key => text()();
  TextColumn get payload => text()();
  IntColumn get createdAt => integer().map(const UtcConverter())();
  IntColumn get attempts => integer().withDefault(const Constant(0))();

  /// Not to be sent before this.
  IntColumn get retryAt => integer().map(const UtcConverter())();

  @override
  List<Set<Column>> get uniqueKeys => [
    {topic, key},
  ];

  @override
  bool get isStrict => true;
}
