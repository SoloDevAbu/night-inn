import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/recording/sound_clip.dart';
import 'package:night_inn/features/native/native.dart';

final _clipsProvider = StreamProvider<List<SoundClip>>(
  (ref) => ref.watch(recordingRepositoryProvider).watchAll(),
);

/// Deletes the files that were made to be shared: when the app starts, because
/// they are no use after that, and when a recording is deleted, because one of
/// them may contain it. Keep it running from the start of the app.
final exportKeeperProvider = Provider<void>((ref) {
  void clean() => unawaited(_deleteExports(ref));
  clean();
  // The app reports every provider that fails.
  ref.listen(_clipsProvider, (before, now) {
    if (now case AsyncData(value: final left)) {
      final ids = {for (final clip in left) clip.id};
      final had = before?.value ?? const [];
      if (had.any((clip) => !ids.contains(clip.id))) clean();
    }
  }, onError: (_, _) {});
});

Future<void> _deleteExports(Ref ref) async {
  try {
    await ref.read(revealExporterProvider).deleteExports();
  } on Object catch (error, stack) {
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'night_inn',
        context: ErrorDescription('while deleting exported files'),
      ),
    );
  }
}
