import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/app/recovery/game_files.dart';
import 'package:night_inn/app/recovery/start_log.dart';
import 'package:night_inn/data/providers.dart';

/// Keeps a copy of the inn on the phone for the day its database breaks: a new
/// one after every settled night, which is when progress is made.
final innCopyKeeperProvider = Provider<void>((ref) {
  final folders = ref.watch(appFoldersProvider);
  final files = GameFiles(folders);
  var last = Future<void>.value();

  Future<void> copy() async {
    // Tests keep their database in memory.
    if (!files.exists) return;
    try {
      await files.copy();
    } on DatabaseDamaged {
      // The next start checks it, and offers the copy from before.
      StartLog(folders.root).suspect();
    } on Object catch (error, stack) {
      // Such as full storage. The old copy is still there.
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'night_inn',
          context: ErrorDescription('while copying the inn'),
        ),
      );
    }
  }

  ref.listen(settledNightsProvider, (before, now) {
    final (was, count) = (before?.value, now.value);
    // Without a night there is nothing worth keeping yet.
    if (count == null || count == 0 || count == was) return;
    final isNewNight = was != null;
    final madeAt = files.copyMadeAt;
    final age = madeAt == null
        ? null
        : ref.read(clockProvider)().difference(madeAt);
    // A negative age means that the clock was wrong.
    final isOld = age == null || age.isNegative || age.inHours >= 24;
    // One at a time, because they use the same file on the way.
    if (isNewNight || isOld) last = last.then((_) => copy());
  }, fireImmediately: true);
});
