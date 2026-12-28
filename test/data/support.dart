import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/db/app_database.dart';

/// An empty database that lives as long as the test.
AppDatabase memoryDatabase() {
  final db = AppDatabase(NativeDatabase.memory());
  addTearDown(db.close);
  return db;
}

Directory tempFolder() {
  final folder = Directory.systemTemp.createTempSync('night_inn_test');
  addTearDown(() => folder.deleteSync(recursive: true));
  return folder;
}

/// Every row of every table, to show that nothing changed.
Future<Map<String, List<Map<String, Object?>>>> dump(AppDatabase db) async => {
  for (final table in db.allTables)
    table.actualTableName: [
      for (final row
          in await db
              .customSelect(
                'SELECT * FROM "${table.actualTableName}" ORDER BY rowid',
              )
              .get())
        row.data,
    ],
};
