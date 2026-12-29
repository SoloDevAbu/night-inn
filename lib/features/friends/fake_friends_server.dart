import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/domain/friends/gift.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/features/friends/friends_server.dart';

/// Friends in memory, for tests and for `--dart-define=FAKE_BACKEND=true`.
/// Typing in [goodCode] makes a friend with an inn to visit.
class FakeFriendsServer implements FriendsServer {
  static const goodCode = 'MNGHT0WL';

  /// Makes every request fail.
  BackendProblem? problem;
  String? problemCode;

  /// What the next call of [addFriend] returns, instead of looking at the code.
  AddResult? nextResult;

  String name = 'Innkeeper';
  final friends = <Friend>[];
  final inns = <String, FriendInn>{};
  final gifts = <Gift>[];
  final past = <PastPerson>[];
  final blocked = <BlockedPerson>[];
  final reports = <(String, ReportReason)>[];
  final sent = <(String friendId, GiftKind, String contentId)>[];
  var _codes = 0;

  Future<Reply<T>> _answer<T>(T Function() work) async => switch (problem) {
    final problem? => Failed(problem, problemCode),
    null => Done(work()),
  };

  @override
  Future<Reply<String>> loadName() => _answer(() => name);

  @override
  Future<Reply<void>> rename(String name) => _answer(() => this.name = name);

  @override
  Future<Reply<FriendCode>> loadCode({bool renew = false}) => _answer(() {
    if (renew) _codes++;
    return FriendCode(
      code: '7KB${_codes}QX4T',
      expiresAt: DateTime.utc(2027, 1, 4, 12),
    );
  });

  @override
  Future<Reply<AddResult>> addFriend(String code) => _answer(() {
    if (nextResult case final result?) return result;
    if (code.toUpperCase().replaceAll(RegExp('[^0-9A-Z]'), '') != goodCode) {
      return AddResult.unknownCode;
    }
    const id = 'mina';
    if (friends.any((friend) => friend.id == id)) {
      return AddResult.alreadyFriends;
    }
    friends.add(Friend(id: id, name: 'Mina', innName: 'The Drowsy Owl'));
    inns[id] = FriendInn(
      inn: Inn(
        id: id,
        name: 'The Drowsy Owl',
        seed: 5,
        areas: [
          Area(AreaId.lobby, level: 2),
          Area(AreaId.bedrooms),
          Area(AreaId.kitchen, damage: 30),
        ],
      ),
      decorations: const [],
      guestIds: const [],
    );
    return AddResult.added;
  });

  @override
  Future<Reply<List<Friend>>> loadFriends() => _answer(() => [...friends]);

  @override
  Future<Reply<void>> removeFriend(String id) => _answer(() {
    final Friend(:name, :innName) = friends.firstWhere(
      (friend) => friend.id == id,
    );
    past.add(PastPerson(id: id, name: name, innName: innName));
    _leave(id);
  });

  void _leave(String id) {
    friends.removeWhere((friend) => friend.id == id);
    inns.remove(id);
    gifts.removeWhere((gift) => gift.senderId == id);
  }

  @override
  Future<Reply<FriendInn?>> loadInn(String friendId) =>
      _answer(() => inns[friendId]);

  @override
  Future<Reply<void>> send({
    required String id,
    required String friendId,
    required GiftKind kind,
    required String contentId,
  }) async {
    final index = friends.indexWhere((friend) => friend.id == friendId);
    if (problem == null && friends[index].sent.contains(kind)) {
      return const Failed(BackendProblem.refused, FriendsServer.alreadySent);
    }
    return await _answer(() {
      final Friend(:name, :innName, sent: before) = friends[index];
      friends[index] = Friend(
        id: friendId,
        name: name,
        innName: innName,
        sent: {...before, kind},
      );
      sent.add((friendId, kind, contentId));
    });
  }

  @override
  Future<Reply<List<Gift>>> loadGifts() => _answer(() => [...gifts]);

  @override
  Future<Reply<void>> markOpened(Iterable<String> giftIds) =>
      _answer(() => gifts.removeWhere((gift) => giftIds.contains(gift.id)));

  @override
  Future<Reply<void>> block(String id, {ReportReason? reason}) => _answer(() {
    final name = [
      for (final friend in friends) (friend.id, friend.name),
      for (final person in past) (person.id, person.name),
    ].firstWhere((person) => person.$1 == id).$2;
    blocked.add(BlockedPerson(id: id, name: name));
    past.removeWhere((person) => person.id == id);
    if (reason != null) reports.add((id, reason));
    _leave(id);
  });

  @override
  Future<Reply<List<PastPerson>>> loadPastPeople() => _answer(() => [...past]);

  @override
  Future<Reply<List<BlockedPerson>>> loadBlocked() =>
      _answer(() => [...blocked]);

  @override
  Future<Reply<void>> unblock(String id) =>
      _answer(() => blocked.removeWhere((person) => person.id == id));
}
