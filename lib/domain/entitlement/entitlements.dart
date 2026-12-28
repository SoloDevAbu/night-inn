import 'package:night_inn/domain/core/utc.dart';
import 'package:night_inn/domain/core/value.dart';

/// Stored by name, so do not rename.
enum PlanKind { trial, monthly, yearly }

final class Subscription extends Value {
  new({required this.kind, required DateTime expiresAt})
    : expiresAt = requireUtc(expiresAt, 'expiresAt');

  final PlanKind kind;
  final DateTime expiresAt;

  @override
  List<Object?> get props => [kind, expiresAt];
}

/// What the user has paid for, as last confirmed by the store.
final class Entitlements extends Value {
  new({
    required DateTime checkedAt,
    this.subscription,
    Set<String> packIds = const {},
  }) : checkedAt = requireUtc(checkedAt, 'checkedAt'),
       packIds = Set.unmodifiable(packIds);

  /// A renewal cannot be seen while offline, so a plan that ran out keeps
  /// working for this long.
  static const offlineGrace = Duration(days: 3);

  final Subscription? subscription;

  /// Decoration packs. They are bought once and never run out.
  final Set<String> packIds;
  final DateTime checkedAt;

  bool isPremiumAt(DateTime now) {
    final expiresAt = subscription?.expiresAt;
    if (expiresAt == null) return false;
    // The store saw the plan as over, so there is no renewal to wait for.
    if (!checkedAt.isBefore(expiresAt)) return false;
    return now.isBefore(expiresAt.add(offlineGrace));
  }

  bool ownsPack(String packId) => packIds.contains(packId);

  @override
  List<Object?> get props => [subscription, packIds, checkedAt];
}
