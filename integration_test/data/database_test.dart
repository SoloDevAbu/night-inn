import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/inn/inn_repository.dart';
import 'package:night_inn/domain/inn/inn.dart';

/// The app brings its own SQLite. This shows that it is there on Android and
/// can write to the phone's storage.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  test('the inn is still there after a restart', () async {
    final folder = Directory.systemTemp.createTempSync('database_test');
    addTearDown(() => folder.deleteSync(recursive: true));
    final file = File('${folder.path}/inn.sqlite');
    final inn = Inn.fresh(id: 'inn', name: 'Inn', seed: 7);

    final first = AppDatabase.open(file);
    await InnRepository(first).create(inn);
    await first.close();

    final second = AppDatabase.open(file);
    addTearDown(second.close);
    expect(await InnRepository(second).load(), inn);
  });
}
