import 'dart:io';

import 'package:night_inn/data/app_folders.dart';

/// Where shared_preferences keeps the settings on Android. The plugin cannot
/// delete a file that it cannot read, and it has no other way to start afresh.
///
/// integration_test/recovery/recovery_test.dart notices if a new version of the
/// plugin moves it.
final class SettingsFile {
  const new(this._folders);

  final AppFolders _folders;

  File get file => File(
    '${_folders.root.path}/datastore/FlutterSharedPreferences.preferences_pb',
  );

  void delete() {
    if (file.existsSync()) file.deleteSync();
  }
}
