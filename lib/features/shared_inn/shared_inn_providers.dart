import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/remote/fake_backend.dart';
import 'package:night_inn/data/remote/remote_providers.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/features/friends/friends.dart';
import 'package:night_inn/features/shared_inn/fake_shared_inn_server.dart';
import 'package:night_inn/features/shared_inn/shared_builder.dart';
import 'package:night_inn/features/shared_inn/shared_inn_server.dart';
import 'package:night_inn/features/shared_inn/shared_nights.dart';
import 'package:night_inn/features/shared_inn/shared_payments.dart';
import 'package:night_inn/features/shared_inn/supabase_shared_inn_server.dart';

/// Null in a build without a server.
final sharedInnServerProvider = Provider<SharedInnServer?>((ref) {
  if (ref.watch(backendProvider).value is FakeBackend) {
    return FakeSharedInnServer();
  }
  final client = ref.watch(supabaseClientProvider).value;
  return client == null ? null : SupabaseSharedInnServer(client);
});

/// The id of the user who had no shared inn when the app last looked. They need
/// no connection every morning. Anyone else may have one, such as somebody who
/// has moved to this phone.
final NotifierProvider<SettingNotifier<String>, String> innFreeUserProvider =
    settingProvider('shared_inn.inn_free_user', '');

/// The shared inn, and who asks the user to join theirs.
final AsyncNotifierProvider<SharedHouseNotifier, Reply<SharedHouse>>
sharedHouseProvider = AsyncNotifierProvider.autoDispose(
  SharedHouseNotifier.new,
);

final class SharedHouseNotifier extends AsyncNotifier<Reply<SharedHouse>> {
  static const _what = 'shared inn';

  @override
  Future<Reply<SharedHouse>> build() async {
    final innFreeUser = ref.watch(innFreeUserProvider.notifier);
    final me = ref.watch(friendsUserProvider)?.id;
    final reply = await askRemembered(
      ref,
      _what,
      ref.watch(sharedInnServerProvider),
      (server) => server.loadHouse(),
    );
    if (!ref.mounted || reply is! Done<SharedHouse>) return reply;
    final inn = reply.value.inn;
    if (me != null && (inn == null) != (ref.read(innFreeUserProvider) == me)) {
      await innFreeUser.set(inn == null ? me : '');
      if (!ref.mounted) return reply;
    }
    // The user may have built something while the answer was on its way.
    if (state.value case Done(value: SharedHouse(inn: final shown?))
        when inn != null &&
            shown.inn.id == inn.inn.id &&
            shown.version > inn.version) {
      return state.value!;
    }
    return reply;
  }

  /// Shows what the server has just saved.
  void show(SharedHouse house) {
    rememberAnswer(ref, _what, house);
    state = AsyncData(Done(house));
  }
}

/// Null in a build without a server.
final sharedBuilderProvider = Provider<SharedBuilder?>((ref) {
  final server = ref.watch(sharedInnServerProvider);
  if (server == null) return null;
  return SharedBuilder(
    server: server,
    newId: ref.watch(newIdProvider),
    read: () => ref.read(sharedHouseProvider.exists)
        ? ref.read(sharedHouseProvider).value
        : null,
    show: (house) {
      // The user may have left the screens meanwhile.
      if (!ref.read(sharedHouseProvider.exists)) return;
      ref.read(sharedHouseProvider.notifier).show(house);
    },
    reload: () => ref.invalidate(sharedHouseProvider),
  );
});

/// Null in a build without a server.
final sharedPaymentsProvider = Provider<SharedPayments?>((ref) {
  final server = ref.watch(sharedInnServerProvider);
  if (server == null) return null;
  return SharedPayments(
    server: server,
    settings: ref.watch(settingsStoreProvider),
    wallet: ref.watch(walletRepositoryProvider),
    clock: ref.watch(clockProvider),
    newId: ref.watch(newIdProvider),
  );
});

final _sharedNightsProvider = Provider<SharedNights?>((ref) {
  final server = ref.watch(sharedInnServerProvider);
  if (server == null) return null;
  return SharedNights(
    server: server,
    settings: ref.watch(settingsStoreProvider),
    nights: ref.watch(nightRepositoryProvider),
    clock: ref.watch(clockProvider),
    zone: ref.watch(timeZoneProvider),
  );
});

/// Brings the user's nights and payments to the shared inn, even if nobody
/// opens the screen. Runs from the start of the app.
final sharedInnKeeperProvider = Provider<void>((ref) {
  final me = ref.watch(friendsUserProvider)?.id;
  if (me == null) return;
  final payments = ref.watch(sharedPaymentsProvider);
  final nights = ref.watch(_sharedNightsProvider);
  if (payments == null || nights == null) return;
  if (me == ref.watch(innFreeUserProvider) && !payments.isWaiting(me)) return;

  // An error in it is one of this phone, such as a full disk, and goes to the
  // crash report.
  Future<void> bring(Reply<SharedHouse>? reply) async {
    if (reply is! Done<SharedHouse>) return;
    final inn = reply.value.inn;
    // Also without an inn: then the coins come back.
    final arrived = await payments.deliver(me);
    final counted = inn != null && await nights.report(me, inn.inn);
    if ((arrived || counted) && ref.mounted) {
      ref.invalidate(sharedHouseProvider);
    }
  }

  ref
    ..listen(sharedHouseProvider, (_, house) {
      if (!house.isLoading) unawaited(bring(house.value));
    }, fireImmediately: true)
    ..listen(settledNightsProvider, (_, _) {
      unawaited(bring(ref.read(sharedHouseProvider).value));
    });
});
