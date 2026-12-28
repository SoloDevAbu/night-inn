import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Where the app keeps its files. Other apps cannot read them, and
/// data_extraction_rules.xml keeps them out of backups.
final class AppFolders {
  const new(this.root);

  static Future<AppFolders> find() async =>
      AppFolders(await getApplicationSupportDirectory());

  /// `Context.getFilesDir()` on Android.
  final Directory root;

  File get database => File('${root.path}/night_inn.sqlite');

  /// Holds nothing but clips, because deleting all recordings empties it. It
  /// does not exist until the first recording.
  Directory get recordings => Directory('${root.path}/recordings');
}
