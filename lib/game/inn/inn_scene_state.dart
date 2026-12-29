import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';

/// Everything that the scene shows, apart from the time of day.
final class InnSceneState extends Value {
  new({
    required this.inn,
    Iterable<OwnedDecoration> decorations = const [],
    Iterable<String> guestIds = const [],
    this.eventId,
  }) : decorations = List.unmodifiable(decorations),
       guestIds = List.unmodifiable(guestIds);

  final Inn inn;

  /// The ones in storage are not drawn.
  final List<OwnedDecoration> decorations;

  /// Who is at the inn now. The first ones get the beds.
  final List<String> guestIds;

  /// The seasonal event that the inn is dressed up for. The scene ignores one
  /// that it has no art for.
  final String? eventId;

  @override
  List<Object?> get props => [inn, decorations, guestIds, eventId];
}
