import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/remote/account_keeper.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/remote/fake_backend.dart';
import 'package:night_inn/data/remote/remote_providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/friends/gift.dart';
import 'package:night_inn/features/friends/fake_friends_server.dart';
import 'package:night_inn/features/friends/friends_server.dart';
import 'package:night_inn/features/friends/gift_exchange.dart';
import 'package:night_inn/features/friends/supabase_friends_server.dart';

/// Null in a build without a server.
final friendsServerProvider = Provider<FriendsServer?>((ref) {
  if (ref.watch(backendProvider).value is FakeBackend) {
    return FakeFriendsServer();
  }
  final client = ref.watch(supabaseClientProvider).value;
  return client == null ? null : SupabaseFriendsServer(client);
});

enum FriendsAccess {
  noServer,

  /// Offline since the first start, or signed out.
  noAccount,

  /// The user still has to say which inn to keep. A gift that is opened now
  /// could be gone a moment later.
  unfinished,
  ready,
}

final friendsAccessProvider = Provider<FriendsAccess>(
  (ref) => switch (ref.watch(accountKeeperProvider)) {
    NoServer() => FriendsAccess.noServer,
    Guest(account: null) => FriendsAccess.noAccount,
    LookingForInn() || ChoosingInn() => FriendsAccess.unfinished,
    Guest() || SignedIn() => FriendsAccess.ready,
  },
);

/// The user whose friends these are. Null until friends can be used.
final friendsUserProvider = Provider<Account?>(
  (ref) => ref.watch(friendsAccessProvider) == FriendsAccess.ready
      ? switch (ref.watch(accountKeeperProvider)) {
          Guest(:final account) => account,
          SignedIn(:final account) => account,
          _ => null,
        }
      : null,
);

/// Whether the user would lose their friends together with the phone.
final isGuestProvider = Provider<bool>(
  (ref) => ref.watch(friendsUserProvider)?.isGuest ?? false,
);

/// Loads everything about friends again when it changes, which it also does
/// when the user comes back to the app.
final friendsRefreshProvider = NotifierProvider<FriendsRefresh, int>(
  FriendsRefresh.new,
);

final class FriendsRefresh extends Notifier<int> {
  @override
  int build() {
    final listener = AppLifecycleListener(onResume: now);
    ref.onDispose(listener.dispose);
    return 0;
  }

  void now() => state++;

  /// Like [now], but even without a connection nothing old is shown again.
  /// Someone who was just blocked should be gone.
  void afterGoodbye() {
    ref.invalidate(_memoryProvider);
    now();
  }
}

/// What [load] gets from [server], for as long as a screen shows it.
Future<Reply<T>> askOnline<S extends Object, T>(
  Ref ref,
  S? server,
  Future<Reply<T>> Function(S server) load,
) async {
  ref.watch(friendsRefreshProvider);
  final user = ref.watch(friendsUserProvider);
  if (user == null || server == null) {
    return const Failed(BackendProblem.signedOut);
  }
  return await load(server);
}

/// Like [askOnline], but keeps the last answer while there is no connection.
/// People leave the app to look up a code or a message, and should find the
/// screen as it was. [what] tells the answers apart.
Future<Reply<T>> askRemembered<S extends Object, T>(
  Ref ref,
  String what,
  S? server,
  Future<Reply<T>> Function(S server) load,
) async {
  final memory = ref.watch(
    _memoryProvider((what: what, user: ref.watch(friendsUserProvider)?.id)),
  );
  final reply = await askOnline(ref, server, load);
  switch (reply) {
    case Done():
      memory.answer = reply;
    case Failed(problem: BackendProblem.unreachable || BackendProblem.tooMany):
      if (memory.answer case final Done<T> last) return last;
    case Failed():
  }
  return reply;
}

/// Lets [askRemembered] fall back on [value], which the user has just changed
/// themselves.
void rememberAnswer<T>(Ref ref, String what, T value) {
  final user = ref.read(friendsUserProvider)?.id;
  ref.read(_memoryProvider((what: what, user: user))).answer = Done(value);
}

Future<Reply<T>> _online<T>(
  Ref ref,
  Future<Reply<T>> Function(FriendsServer server) load,
) => askOnline(ref, ref.watch(friendsServerProvider), load);

Future<Reply<T>> _remembered<T>(
  Ref ref,
  String what,
  Future<Reply<T>> Function(FriendsServer server) load,
) => askRemembered(ref, what, ref.watch(friendsServerProvider), load);

class _Memory {
  Object? answer;
}

// The type of a family has no public name.
// ignore: specify_nonobvious_property_types
final _memoryProvider = Provider.autoDispose
    .family<_Memory, ({String what, String? user})>((_, _) => _Memory());

final FutureProvider<Reply<List<Friend>>> friendListProvider =
    FutureProvider.autoDispose(
      (ref) => _remembered(ref, 'friends', (server) => server.loadFriends()),
    );

// Not remembered, because an old code may have stopped working.
final FutureProvider<Reply<FriendCode>> friendCodeProvider =
    FutureProvider.autoDispose(
      (ref) => _online(ref, (server) => server.loadCode()),
    );

final FutureProvider<Reply<String>> ownNameProvider =
    FutureProvider.autoDispose(
      (ref) => _remembered(ref, 'name', (server) => server.loadName()),
    );

final FutureProvider<Reply<List<BlockedPerson>>> blockedPeopleProvider =
    FutureProvider.autoDispose(
      (ref) => _online(ref, (server) => server.loadBlocked()),
    );

// The type of a family has no public name.
// ignore: specify_nonobvious_property_types
final friendInnProvider = FutureProvider.autoDispose
    .family<Reply<FriendInn?>, String>(
      (ref, id) =>
          _remembered(ref, 'inn of $id', (server) => server.loadInn(id)),
    );

final FutureProvider<Reply<List<PastPerson>>> pastPeopleProvider =
    FutureProvider.autoDispose(
      (ref) => _online(ref, (server) => server.loadPastPeople()),
    );

final FutureProvider<Reply<List<Gift>>> waitingGiftsProvider =
    FutureProvider.autoDispose(
      (ref) => _online(ref, (_) => ref.watch(giftExchangeProvider)!.load()),
    );

/// Null in a build without a server.
final giftExchangeProvider = Provider<GiftExchange?>((ref) {
  final server = ref.watch(friendsServerProvider);
  if (server == null) return null;
  return GiftExchange(
    server: server,
    wallet: ref.watch(walletRepositoryProvider),
    inns: ref.watch(innRepositoryProvider),
    decorations: ref.watch(decorationRepositoryProvider),
    book: ref.watch(guestBookRepositoryProvider),
    clock: ref.watch(clockProvider),
    zone: ref.watch(timeZoneProvider),
    newId: ref.watch(newIdProvider),
  );
});

/// The pictures of the pranksters, kept in memory while a screen shows them.
final FutureProvider<PixelSpriteSheet> monsterSheetProvider =
    FutureProvider.autoDispose<PixelSpriteSheet>((ref) async {
      var unused = false;
      PixelSpriteSheet? sheet;
      ref.onDispose(() {
        unused = true;
        sheet?.dispose();
      });
      final loaded = await PixelSpriteSheet.load(
        'assets/sprites/monsters.json',
        bundle: rootBundle,
      );
      // The user can leave before the picture has loaded.
      if (unused) {
        loaded.dispose();
      } else {
        sheet = loaded;
      }
      return loaded;
      // The file is part of the app, so another try would fail as well.
    }, retry: (_, _) => null);
