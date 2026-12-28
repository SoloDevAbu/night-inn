import 'package:night_inn/domain/core/utc.dart';
import 'package:night_inn/domain/core/value.dart';

/// Stored by name, so do not rename.
enum SoundKind { snoring, sleepTalk }

/// A short recording from the night. It and its [transcript] never leave the
/// phone unless the user shares them.
final class SoundClip extends Value {
  new({
    required this.id,
    required this.nightId,
    required this.kind,
    required DateTime startedAt,
    required this.length,
    required this.fileName,
    this.transcript,
  }) : startedAt = requireUtc(startedAt, 'startedAt') {
    if (length <= Duration.zero) throw ArgumentError.value(length, 'length');
    if (!RegExp(r'^\w[\w.-]*$').hasMatch(fileName)) {
      throw ArgumentError('Must be a plain file name', 'fileName');
    }
  }

  final String id;
  final String nightId;
  final SoundKind kind;
  final DateTime startedAt;
  final Duration length;

  /// Inside the app's private recordings folder. Not a path, so deleting a clip
  /// can never reach a file elsewhere.
  final String fileName;

  /// Null until the phone has turned the speech into text.
  final String? transcript;

  SoundClip withTranscript(String transcript) => SoundClip(
    id: id,
    nightId: nightId,
    kind: kind,
    startedAt: startedAt,
    length: length,
    fileName: fileName,
    transcript: transcript,
  );

  @override
  List<Object?> get props => [
    id,
    nightId,
    kind,
    startedAt,
    length,
    fileName,
    transcript,
  ];
}
