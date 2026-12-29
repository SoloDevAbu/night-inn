import 'dart:async';
import 'dart:io';

import 'package:drift/isolate.dart' show DriftRemoteException;
import 'package:drift/native.dart' show SqliteException;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:ni_alarm/ni_alarm.dart';
import 'package:ni_blocking/ni_blocking.dart';
import 'package:night_inn/app/recovery/game_files.dart';
import 'package:night_inn/app/recovery/settings_file.dart';
import 'package:night_inn/app/recovery/start_log.dart';
import 'package:night_inn/app/registry.dart';
import 'package:night_inn/app/router.dart';
import 'package:night_inn/app/start.dart';
import 'package:night_inn/data/app_folders.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/remote/account_keeper.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
import 'package:night_inn/features/alarm/alarm.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/recording/recording.dart';

/// Why the app cannot start.
enum StartProblem {
  /// The settings cannot be read.
  settings,

  /// The database is damaged or gone.
  innDamaged,

  /// A newer version of the app has used the database.
  innTooNew,
  storageFull,

  /// The app closed by itself on each of the last starts.
  keepsClosing,

  /// Anything else. Nothing is known to be broken.
  unknown,
}

/// The app closed by itself several times in a row. For the crash report.
final class AppKeptClosing implements Exception {
  const new();
}

/// How a start went.
sealed class StartResult {
  const new();
}

final class Running extends StartResult {
  const new(this.container, this._db);

  final ProviderContainer container;
  final AppDatabase _db;
}

final class Stuck extends StartResult {
  const new(this.problem, {this.copyMadeAt, this.appsAreOpen = true});

  final StartProblem problem;

  /// In UTC. When the copy of the inn was made that can be brought back. Null
  /// if there is none, or if the inn itself is fine.
  final DateTime? copyMadeAt;

  /// False if the phone may still block apps.
  final bool appsAreOpen;
}

sealed class _Opening {
  const new();
}

final class _Opened extends _Opening {
  const new(this.db);

  final AppDatabase db;
}

final class _NotOpened extends _Opening {
  const new(this.error, this.stack);

  final Object error;
  final StackTrace stack;
}

/// Starts the app, and repairs what keeps it from starting.
///
/// Whatever happens, a start that fails opens the blocked apps, because the app
/// cannot offer its emergency unlock, and never touches the alarm. Nothing is
/// deleted unless the user asks for it.
final class AppStarter {
  new({
    this._findFolders = AppFolders.find,
    this._openSettings = SettingsStore.open,
    this._openDatabase = AppDatabase.open,
    this._overrides = const [],
  }) : _plugins = ProviderContainer(overrides: _overrides);

  final Future<AppFolders> Function() _findFolders;
  final Future<SettingsStore> Function() _openSettings;
  final AppDatabase Function(File file) _openDatabase;
  final List<Override> _overrides;

  Future<void> _leaving = Future.value();

  /// Ends an app that no screen uses any more. Nothing is repaired before that
  /// is done.
  Future<void> leave(Running app) => _leaving = _end(app);

  Future<void> _end(Running app) async {
    app.container.dispose();
    // What is still running gets a moment to finish. A database that closes
    // under it turns each query into an error that nobody can catch.
    await Future<void>.delayed(const Duration(milliseconds: 500));
    await _quietly(app._db.close);
    // The app may have blocked the apps again on its way out.
    await _quietly(blocker.stop);
  }

  /// Holds only the native plugins, which also work when the app does not.
  final ProviderContainer _plugins;

  /// Longer than any of the plugins needs.
  static const _patience = Duration(seconds: 5);

  /// Called when the database turns out to be damaged while the app runs.
  void Function(Stuck stuck)? onStuck;

  AppFolders? _folders;
  bool _isCounted = false;

  /// Whether the user was told that the app keeps closing, and goes on anyway.
  bool _isWarned = false;

  /// What went wrong last. Reported once the app runs, because only then does
  /// anyone know whether the user agreed to crash reports.
  (Object, StackTrace)? _failure;

  GentleAlarm get alarm => _plugins.read(gentleAlarmProvider);
  AppBlocker get blocker => _plugins.read(appBlockerProvider);

  /// With [basicsOnly], leaves out whatever the night does not need.
  Future<StartResult> start({bool basicsOnly = false}) =>
      _start(basicsOnly: basicsOnly);

  Future<StartResult> _start({
    bool basicsOnly = false,
    bool isNewInn = false,
  }) async {
    await _leaving;
    final AppFolders folders;
    try {
      folders = _folders ??= await _findFolders();
    } on Object catch (error, stack) {
      return await _stuck(StartProblem.unknown, error, stack);
    }
    final log = StartLog(folders.root);
    if (!_isCounted) {
      _isCounted = true;
      if (log.begin() >= StartLog.tooMany && !_isWarned) {
        _isWarned = true;
        return await _stuck(
          StartProblem.keepsClosing,
          const AppKeptClosing(),
          StackTrace.current,
        );
      }
    }
    // Reads the nights, so the database has to wait.
    final isUnfinished = log.wantsNewSettings;
    final opening = isUnfinished ? null : _openInn(folders, isNew: isNewInn);
    // Both at once, because the first frame waits for them.
    final SettingsStore settings;
    try {
      settings = isUnfinished
          ? await _makeNewSettings(folders)
          : await _openSettings();
    } on Object catch (error, stack) {
      if (await opening case _Opened(:final db)?) await _quietly(db.close);
      return await _stuck(StartProblem.settings, error, stack);
    }
    switch (await (opening ?? _openInn(folders, isNew: isNewInn))) {
      case _Opened(:final db):
        return _run(folders, settings, db, basicsOnly: basicsOnly);
      case _NotOpened(:final error, :final stack):
        return await _stuck(_problemOf(error), error, stack);
    }
  }

  /// Never throws, because nobody may be waiting for it yet.
  Future<_Opening> _openInn(AppFolders folders, {required bool isNew}) async {
    final log = StartLog(folders.root);
    AppDatabase? db;
    try {
      final files = GameFiles(folders);
      if (files.isLost && !isNew ||
          log.isSuspect && files.exists && await files.isDamaged()) {
        throw const DatabaseDamaged();
      }
      log.trust();
      db = _openDatabase(folders.database);
      // Opens the file, which only happens with the first query.
      await db.customSelect('SELECT 1').get();
      return _Opened(db);
    } on Object catch (error, stack) {
      await _quietly(() async => await db?.close());
      return _NotOpened(error, stack);
    }
  }

  Running _run(
    AppFolders folders,
    SettingsStore settings,
    AppDatabase db, {
    required bool basicsOnly,
  }) {
    final container = createAppContainer(
      [
        appFoldersProvider.overrideWithValue(folders),
        settingsStoreProvider.overrideWithValue(settings),
        databaseProvider.overrideWithValue(db),
        ..._overrides,
      ],
      createRouter: () => createAppRouter(stillScene: basicsOnly),
      startup: basicsOnly ? basicProviders : startupProviders,
    );
    _isChecking = false;
    if (_failure case (final error, final stack)?) {
      _failure = null;
      container.read(telemetryProvider).reportError(error, stack);
    }
    return Running(container, db);
  }

  /// The app runs well, or the user left it.
  void holds() {
    if (_folders case final folders?) StartLog(folders.root).holds();
    _isWarned = false;
  }

  bool _isChecking = false;

  /// Hands every error that nobody caught to [notice] as well, next to what
  /// already happens with it.
  void watchErrors() {
    final flutterBefore = FlutterError.onError;
    FlutterError.onError = (details) {
      flutterBefore?.call(details);
      notice(details.exception);
    };
    final platform = PlatformDispatcher.instance;
    final platformBefore = platform.onError;
    platform.onError = (error, stack) {
      notice(error);
      // False keeps the usual message in the phone's log.
      return platformBefore?.call(error, stack) ?? false;
    };
  }

  /// Looks closer if [error] says that the database is damaged. Half of the app
  /// would stay empty, without a word about why.
  void notice(Object error) {
    final folders = _folders;
    if (_isChecking || folders == null) return;
    if (_problemOf(error) != StartProblem.innDamaged) return;
    // Nobody could show it yet. The next start looks instead.
    if (onStuck == null) return StartLog(folders.root).suspect();
    _isChecking = true;
    unawaited(_checkDatabase(error, StackTrace.current));
  }

  Future<void> _checkDatabase(Object error, StackTrace stack) async {
    final folders = _folders!;
    // In case the app is closed in the meantime.
    final log = StartLog(folders.root)..suspect();
    var isDamaged = false;
    await _quietly(
      () async => isDamaged = await GameFiles(folders).isDamaged(),
    );
    if (isDamaged) {
      onStuck?.call(await _stuck(StartProblem.innDamaged, error, stack));
    } else {
      log.trust();
    }
    // Stays set after that, because the broken app goes on failing for a while.
    _isChecking = isDamaged;
  }

  /// Puts the last copy of the inn in place of the damaged one, then starts.
  Future<StartResult> bringBackCopy() =>
      _replaceInn((files) => files.bringBackCopy(), isNew: false);

  /// Deletes the damaged inn, then starts with a new one.
  Future<StartResult> startNewInn() =>
      _replaceInn((files) async => files.startOver(), isNew: true);

  Future<StartResult> _replaceInn(
    Future<void> Function(GameFiles files) replace, {
    required bool isNew,
  }) async {
    await _leaving;
    try {
      final files = GameFiles(_folders!);
      final settings = await _openSettings();
      // All of this comes first. Without it the new inn would replace the
      // backup online, or silence the alarm of a night that it does not know.
      await AccountKeeper.doubtInn(settings);
      await _keepAlarm(settings);
      await findClipsAgain(settings, await files.nights());
      await replace(files);
      // It was about the old one.
      StartLog(_folders!.root).trust();
    } on Object catch (error, stack) {
      final problem = _problemOf(error);
      return await _stuck(
        problem == StartProblem.storageFull ? problem : StartProblem.innDamaged,
        error,
        stack,
      );
    }
    return await _start(isNewInn: isNew);
  }

  Future<void> _keepAlarm(SettingsStore settings) async {
    AlarmStatus status;
    try {
      status = await alarm.statuses().first.timeout(_patience);
    } on Object catch (error) {
      // No reason to keep anyone out of the app. It asks again before it
      // touches the alarm.
      debugPrint('The alarm did not answer: ${error.runtimeType}');
      return await keepAnyAlarm(settings);
    }
    if (status.nightId case final nightId?
        when status.phase != AlarmPhase.none) {
      await keepAlarmOf(settings, nightId);
    }
  }

  /// Deletes the settings that cannot be read, then starts with new ones. The
  /// inn stays.
  Future<StartResult> startNewSettings() async {
    try {
      // Noted first. If the app is killed on the way, empty settings would look
      // like a first start, which makes an account and uploads the inn.
      StartLog(_folders!.root).wantNewSettings();
    } on FileSystemException catch (error, stack) {
      final problem = _problemOf(error);
      return await _stuck(
        problem == StartProblem.storageFull ? problem : StartProblem.settings,
        error,
        stack,
      );
    }
    return await start();
  }

  /// Can be done again at the next start, as often as it takes.
  Future<SettingsStore> _makeNewSettings(AppFolders folders) async {
    SettingsStore settings;
    try {
      // Fine already if only the rest was cut short.
      settings = await _openSettings();
    } on Object {
      SettingsFile(folders).delete();
      settings = await _openSettings();
    }
    await AccountKeeper.startSignedOut(settings);
    await findClipsAgain(settings, await GameFiles(folders).nights());
    StartLog(folders.root).hasNewSettings();
    return settings;
  }

  Future<Stuck> _stuck(
    StartProblem problem,
    Object error,
    StackTrace stack,
  ) async {
    // Known trouble is not a crash.
    if (_isCounted && problem != StartProblem.keepsClosing) {
      _isCounted = false;
      StartLog(_folders!.root).stopped();
    }
    // The first one, not what a repair ran into later.
    _failure ??= (error, stack);
    // Without its message, which can hold anything.
    debugPrint('Night Inn cannot start: ${problem.name}, ${error.runtimeType}');
    final appsAreOpen = await _quietly(blocker.stop);
    // Its clips could not be saved, and nothing in the app could stop it.
    await _quietly(_plugins.read(nightRecorderProvider).stop);
    return Stuck(
      problem,
      appsAreOpen: appsAreOpen,
      copyMadeAt: problem == StartProblem.innDamaged
          ? GameFiles(_folders!).copyMadeAt
          : null,
    );
  }

  /// Whether [work] was done. The app cannot start either way.
  static Future<bool> _quietly(Future<void> Function() work) async {
    try {
      await work().timeout(_patience);
      return true;
    } on Object catch (error) {
      debugPrint('Failed while recovering: ${error.runtimeType}');
      return false;
    }
  }

  static const _sqliteFull = 13;

  /// "No space left on device".
  static const _noSpace = 28;

  static StartProblem _problemOf(Object error) => switch (error) {
    DriftRemoteException(:final remoteCause) => _problemOf(remoteCause),
    ProviderException(:final exception) => _problemOf(exception),
    DatabaseDamaged() => StartProblem.innDamaged,
    DatabaseTooNew() => StartProblem.innTooNew,
    SqliteException(:final resultCode)
        when GameFiles.isDamageCode(resultCode) =>
      StartProblem.innDamaged,
    SqliteException(resultCode: _sqliteFull) ||
    FileSystemException(
      osError: OSError(errorCode: _noSpace),
    ) => StartProblem.storageFull,
    _ => StartProblem.unknown,
  };
}
