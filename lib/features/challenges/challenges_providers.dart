import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/remote/fake_backend.dart';
import 'package:night_inn/data/remote/remote_providers.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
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
    clock: ref.watch(clockProvider),
    zone: ref.watch(timeZoneProvider),
  );
});

/// Whether the user was in a group when the app last looked. Those who are in
/// none need no connection every morning.
final NotifierProvider<SettingNotifier<bool>, bool> hasGroupsProvider =
    settingProvider('challenges.has_groups', false);

/// The user's groups, once their nights are in them.
final FutureProvider<Reply<List<ChallengeGroup>>> challengeGroupsProvider =
    FutureProvider.autoDispose((ref) async {
      // A night that is settled now counts at once.
      ref.watch(settledNightsProvider);
      final me = ref.watch(friendsUserProvider)?.id;
      final hasGroups = ref.watch(hasGroupsProvider.notifier);
      final reply = await askRemembered(
        ref,
        'groups',
        ref.watch(challengeSyncProvider),
        // Without a user it is not called.
        (sync) => sync.load(me!),
      );
      if (reply case Done(:final value)
          when ref.mounted && value.isNotEmpty != ref.read(hasGroupsProvider)) {
        await hasGroups.set(value.isNotEmpty);
      }
      return reply;
    });

/// Tells the groups about the user's nights, even if nobody opens the screen.
/// Runs from the start of the app.
final challengeKeeperProvider = Provider<void>((ref) {
  if (!ref.watch(hasGroupsProvider)) return;
  if (ref.watch(friendsAccessProvider) != FriendsAccess.ready) return;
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

/// Whether the reward with this id is in the user's wallet.
// The type of a family has no public name.
// ignore: specify_nonobvious_property_types
final isCollectedProvider = FutureProvider.autoDispose.family<bool, String>((
  ref,
  rewardId,
) async {
  // Every payment changes the wallet.
  ref.watch(walletProvider);
  final known = await ref.watch(walletRepositoryProvider).loadKnown([rewardId]);
  return known.isNotEmpty;
});
