import 'package:drift/drift.dart';
import 'package:night_inn/data/db/converters.dart';
import 'package:night_inn/domain/entitlement/entitlements.dart';

/// What the store last confirmed. One row, or none before the first check.
@DataClassName('StoreCheckRow')
class StoreChecks extends Table {
  IntColumn get id => integer()();
  IntColumn get checkedAt => integer().map(const UtcConverter())();

  /// Both null without a subscription.
  TextColumn get plan => textEnum<PlanKind>().nullable()();
  IntColumn get expiresAt => integer().map(const UtcConverter()).nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  List<String> get customConstraints => [
    'CHECK (id = 1)',
    'CHECK (("plan" IS NULL) = (expires_at IS NULL))',
  ];

  @override
  bool get isStrict => true;
}

@DataClassName('OwnedPackRow')
class OwnedPacks extends Table {
  TextColumn get packId => text()();

  @override
  Set<Column> get primaryKey => {packId};

  @override
  bool get isStrict => true;
}
