import 'package:night_inn/domain/core/value.dart';

/// What friends send each other. The server knows these by name, so do not
/// rename.
enum GiftKind {
  /// A decoration, paid by whoever sends it.
  present,

  /// A guest whom the sender has met.
  guest,

  /// A monster that makes a scene and breaks nothing.
  prank,

  /// Help with a damaged area.
  repair,
}

/// Something that a friend sent and that waits to be opened.
final class Gift extends Value {
  const new({
    required this.id,
    required this.senderId,
    required this.kind,
    required this.contentId,
  });

  final String id;
  final String senderId;
  final GiftKind kind;

  /// The id of the decoration, guest, monster or area. It comes from another
  /// phone, so it can be anything.
  final String contentId;

  @override
  List<Object?> get props => [id, senderId, kind, contentId];
}
