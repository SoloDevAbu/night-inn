import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:night_inn/app/night_inn_app.dart';
import 'package:night_inn/app/recovery/game_files.dart';
import 'package:night_inn/app/recovery/recovery_strings.dart';
import 'package:night_inn/app/recovery/settings_file.dart';
import 'package:night_inn/data/app_folders.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/inn/inn_repository.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/settings/settings_store.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/main.dart' as app;

/// Breaks the real files of the app, then gets out of it as a user would. Fakes
/// cannot show where Android keeps the settings and how it reacts to that.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  Future<void> waitFor(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 200 && finder.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(finder, findsOneWidget);
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await waitFor(tester, finder);
    await tester.ensureVisible(finder);
    await tester.pump();
    await tester.tap(finder);
  }

  testWidgets('broken settings and a broken inn can be repaired', (
    tester,
  ) async {
    final folders = await AppFolders.find();
    final db = AppDatabase.open(folders.database);
    await InnRepository(db)
        .create(Inn.fresh(id: 'inn', name: 'Bat Towers', seed: 7));
    await db.close();
    await GameFiles(folders).copy();
    folders.database.writeAsStringSync('not a database ' * 1000);
    // Before anything reads the settings, because Android keeps them in memory.
    SettingsFile(folders).file
      ..createSync(recursive: true)
      ..writeAsBytesSync(List.filled(200, 0xff));

    await app.main();
    await waitFor(tester, find.text(RecoveryStrings.newSettings));
    await tap(tester, find.text(RecoveryStrings.newSettings));
    await tap(tester, find.text(RecoveryStrings.newSettingsConfirm));

    await tap(tester, find.textContaining('Bring back the inn of'));
    await tap(tester, find.text(RecoveryStrings.bringBackConfirm));
    await waitFor(tester, find.byType(NightInnApp));

    // Asks the app itself, to see the database that it really uses.
    final container = ProviderScope.containerOf(
      tester.element(find.byType(NightInnApp)),
    );
    final inn = await container.read(innRepositoryProvider).load();
    expect(inn!.name, 'Bat Towers');
    // The new settings are where this file says they are, and can be saved.
    await (await SettingsStore.open()).write('test', true);
    expect((await SettingsStore.open()).read('test'), true);
    expect(SettingsFile(folders).file.existsSync(), isTrue);
  });
}
