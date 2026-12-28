import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/remote/fake_backend.dart';
import 'package:night_inn/data/remote/outbox_sync.dart';
import 'package:night_inn/data/remote/saved_game_repository.dart';
import 'package:night_inn/data/remote/supabase_backend.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Public client keys, given to the build with --dart-define.
const _url = String.fromEnvironment('SUPABASE_URL');
const _key = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

const bool _hasServer = _url != '' && _key != '';

/// Never in a release, where an account that is not real would be a lie.
const bool _useFake = !kReleaseMode && bool.fromEnvironment('FAKE_BACKEND');

/// Null in a build without the keys.
final supabaseClientProvider = FutureProvider<SupabaseClient?>((ref) async {
  if (!_hasServer) return null;
  final supabase = await Supabase.initialize(
    url: _url,
    publishableKey: _key,
    authOptions: const FlutterAuthClientOptions(
      // Users type in a code, so no link ever has to open the app.
      authFlowType: AuthFlowType.implicit,
      detectSessionInUri: false,
    ),
    // Its messages can hold what was sent.
    debug: false,
  );
  ref.onDispose(supabase.dispose);
  return supabase.client;
});

final backendProvider = FutureProvider<Backend?>((ref) {
  // Answered at once, so that nothing has to load again right after the start.
  if (_useFake) return FakeBackend();
  if (!_hasServer) return null;
  return ref
      .watch(supabaseClientProvider.future)
      .then((client) => client == null ? null : SupabaseBackend(client));
});

final savedGameRepositoryProvider = Provider<SavedGameRepository>(
  (ref) => SavedGameRepository(ref.watch(databaseProvider)),
);

final outboxSyncProvider = Provider<OutboxSync>(
  (ref) => OutboxSync(
    outbox: ref.watch(outboxRepositoryProvider),
    store: ref.watch(settingsStoreProvider),
    now: ref.watch(clockProvider),
  ),
);

/// Whether everything has reached the server.
final isSavedOnlineProvider = StreamProvider<bool>((ref) {
  final db = ref.watch(databaseProvider);
  return db.watchTables([
    db.outboxEntries,
  ], () async => (await db.select(db.outboxEntries).get()).isEmpty);
});
