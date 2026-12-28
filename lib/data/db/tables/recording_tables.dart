import 'package:drift/drift.dart';
import 'package:night_inn/data/db/converters.dart';
import 'package:night_inn/domain/recording/sound_clip.dart';

/// Private. Nothing in here may be sent anywhere or written to a log.
@DataClassName('SoundClipRow')
@TableIndex(name: 'sound_clips_by_night', columns: {#nightId})
class SoundClips extends Table {
  TextColumn get id => text()();

  /// Not a foreign key. A clip outlives a night that is discarded, so the user
  /// can still find it and delete its file.
  TextColumn get nightId => text()();
  TextColumn get kind => textEnum<SoundKind>()();
  IntColumn get startedAt => integer().map(const UtcConverter())();
  IntColumn get length => integer().map(const DurationConverter())();
  TextColumn get fileName => text().unique()();
  TextColumn get transcript => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};

  @override
  bool get isStrict => true;
}
