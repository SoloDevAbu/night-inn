import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/remote/fake_backend.dart';
import 'package:night_inn/data/remote/remote_providers.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/features/challenges/challenge_sync.dart';
import 'package:night_inn/features/challenges/challenges_server.dart';
import 'package:night_inn/features/challenges/fake_challenges_server.dart';
import 'package:night_inn/features/challenges/supabase_challenges_server.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/friends/friends.dart';

/// Null in a build without a server.
final challengesServerProvider = Provider<ChallengesServer?>((ref) {
  if (ref.watch(backendProvider).value case final FakeBackend backend) {
    return FakeChallengesServer(me: () => backend.account?.id ?? 'me');
  }
  final client = ref.watch(supabaseClientProvider).value;
  return client == null ? null : SupabaseChallengesServer(client);
});

/// Null in a build without a server.
final challengeSyncProvider = Provider<ChallengeSync?>((ref) {
  final server = ref.watch(challengesServerProvider);
  if (server == null) return null;
  return ChallengeSync(
    server: server,
    nights: ref.watch(nightRepositoryProvider),
    wallet: ref.watch(walletRepositoryProvider),
    settings: ref.watch(settingsStoreProvider),
    clock: ref.watch(clockProvider),
    zone: ref.watch(timeZoneProvider),
  );
});

/// The id of the user who was in no group when the app last looked. They need
/// no connection every morning. Anyone else may be in one, such as somebody who
/// has moved to this phone.
final NotifierProvider<SettingNotifier<String>, String> groupFreeUserProvider =
    settingProvider('challenges.group_free_user', '');

/// The user's groups, once their nights are in them.
final FutureProvider<Reply<List<ChallengeGroup>>> challengeGroupsProvider =
    FutureProvider.autoDispose((ref) async {
      // A night that is settled now counts at once.
      ref.watch(settledNightsProvider);
      final me = ref.watch(friendsUserProvider)?.id;
      final groupFreeUser = ref.watch(groupFreeUserProvider.notifier);
      final reply = await askRemembered(
        ref,
        'groups',
        ref.watch(challengeSyncProvider),
        // Without a user it is not called.
        (sync) => sync.load(me!),
      );
      if (reply case Done(:final value) when me != null && ref.mounted) {
        final isFree = ref.read(groupFreeUserProvider) == me;
        if (value.isEmpty != isFree) {
          await groupFreeUser.set(value.isEmpty ? me : '');
        }
      }
      return reply;
    });

/// Tells the groups about the user's nights, even if nobody opens the screen.
/// Runs from the start of the app.
final challengeKeeperProvider = Provider<void>((ref) {
  final me = ref.watch(friendsUserProvider)?.id;
  if (me == null || me == ref.watch(groupFreeUserProvider)) return;
  // Loading them does it.
  ref.listen(challengeGroupsProvider, (_, _) {});
});

// The type of a family has no public name.
// ignore: specify_nonobvious_property_types
final groupCodeProvider = FutureProvider.autoDispose
    .family<Reply<FriendCode>, String>(
      (ref, id) => askOnline(
        ref,
        ref.watch(challengesServerProvider),
        (server) => server.loadCode(id),
      ),
    );

/// What has become of the reward for a week that a group won.
// The type of a family has no public name.
// ignore: specify_nonobvious_property_types
final rewardStateProvider = FutureProvider.autoDispose
    .family<RewardState, ({String group, LocalDate week})>((ref, key) async {
      // Every payment changes the wallet.
      ref.watch(walletProvider);
      final sync = ref.watch(challengeSyncProvider)!;
      return await sync.loadReward(key.group, key.week);
    });
