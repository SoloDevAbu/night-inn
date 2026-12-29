import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/remote/saved_game.dart';
import 'package:night_inn/data/remote/supabase_requests.dart';
import 'package:night_inn/domain/friends/gift.dart';
import 'package:night_inn/features/friends/friends_server.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The real server. supabase/README.md describes the tables and functions.
final class SupabaseFriendsServer implements FriendsServer {
  new(this._client, {Duration patience = SupabaseRequests.usualPatience})
    : _requests = SupabaseRequests(_client, patience: patience);

  final SupabaseClient _client;
  final SupabaseRequests _requests;

  /// [send] gets the id of the user.
  Future<Reply<T>> _ask<T>(Future<T> Function(String me) send) async =>
      switch (_requests.account) {
        null => const Failed(BackendProblem.signedOut),
        final account => await _requests.askForData(() => send(account.id)),
      };

  /// Like [_ask], and turns the answer into a [T] with [read].
  Future<Reply<T>> _load<R, T>(
    Future<R> Function(String me) send,
    T Function(R answer) read,
  ) async {
    switch (await _ask(send)) {
      case Failed(:final problem, :final code):
        return Failed(problem, code);
      case Done(:final value):
        try {
          return Done(read(value));
        } on FormatException {
          // Such as an inn from a newer version of the app.
          return const Failed(BackendProblem.refused);
        }
    }
  }

  @override
  Future<Reply<String>> loadName() => _load(
    (me) =>
        _client.from('profiles').select('display_name').eq('id', me).single(),
    (row) => row['display_name']! as String,
  );

  @override
  Future<Reply<void>> rename(String name) => _ask(
    (me) => _client
        .from('profiles')
        .update({'display_name': cleanName(name)})
        .eq('id', me),
  );

  @override
  Future<Reply<FriendCode>> loadCode({bool renew = false}) => _load(
    (_) => _client.rpc<List<Object?>>('friend_code', params: {'renew': renew}),
    (rows) {
      final row = rows.single! as Map<String, Object?>;
      return FriendCode(
        code: row['code']! as String,
        expiresAt: DateTime.parse(row['expires_at']! as String).toUtc(),
      );
    },
  );

  @override
  Future<Reply<AddResult>> addFriend(String code) => _load(
    (_) => _client.rpc<String>('add_friend', params: {'code': code}),
    (result) => switch (result) {
      'added' => AddResult.added,
      'already_friends' => AddResult.alreadyFriends,
      'own_code' => AddResult.ownCode,
      'unknown_code' => AddResult.unknownCode,
      'blocked' => AddResult.blocked,
      'full' => AddResult.full,
      'friend_full' => AddResult.friendFull,
      'too_many_tries' => AddResult.tooManyTries,
      _ => throw const FormatException('Not a result'),
    },
  );

  @override
  Future<Reply<List<Friend>>> loadFriends() => _load(
    (_) => _client
        .from('friend_list')
        .select('id, display_name, inn_name, sent_kinds')
        .order('display_name', ascending: true)
        .order('id', ascending: true),
    (rows) => [
      for (final row in rows)
        Friend(
          id: row['id']! as String,
          name: row['display_name']! as String,
          innName: row['inn_name'] as String?,
          sent: [
            for (final kind in row['sent_kinds']! as List<Object?>)
              ?GiftKind.values.asNameMap()[kind],
          ],
        ),
    ],
  );

  @override
  Future<Reply<void>> removeFriend(String id) => _ask(
    // The two ids are stored in order, so one of these pairs exists.
    (me) => _client
        .from('friendships')
        .delete()
        .or(
          'and(user_a.eq.$me,user_b.eq.$id),and(user_a.eq.$id,user_b.eq.$me)',
        ),
  );

  @override
  Future<Reply<FriendInn?>> loadInn(String friendId) => _load(
    (_) => _client
        .from('inns')
        .select('name, areas, decorations, guests')
        .eq('owner_id', friendId)
        .maybeSingle(),
    (row) => row == null ? null : FriendInn.parse(friendId, row),
  );

  @override
  Future<Reply<void>> send({
    required String id,
    required String friendId,
    required GiftKind kind,
    required String contentId,
  }) => _ask(
    (me) => _client.from('gifts').insert({
      'id': id,
      'sender_id': me,
      'recipient_id': friendId,
      'kind': kind.name,
      'content_id': contentId,
    }),
  );

  @override
  Future<Reply<List<Gift>>> loadGifts() => _load(
    (me) => _client
        .from('gifts')
        .select('id, sender_id, kind, content_id')
        .eq('recipient_id', me)
        .isFilter('opened_at', null)
        .order('sent_on', ascending: true)
        .order('id', ascending: true),
    (rows) => [
      for (final row in rows)
        // A newer version of the app may send other things. They wait for the
        // update.
        if (GiftKind.values.asNameMap()[row['kind']] case final kind?)
          Gift(
            id: row['id']! as String,
            senderId: row['sender_id']! as String,
            kind: kind,
            contentId: row['content_id']! as String,
          ),
    ],
  );

  @override
  Future<Reply<void>> markOpened(Iterable<String> giftIds) => _ask(
    (_) => _client
        .from('gifts')
        // The server puts in its own time.
        .update({'opened_at': 'now'})
        .inFilter('id', giftIds.toList()),
  );

  @override
  Future<Reply<void>> block(String id, {ReportReason? reason}) => _ask(
    (_) => _client.rpc<void>(
      'block_person',
      params: {'person': id, 'report_reason': reason?.name},
    ),
  );

  @override
  Future<Reply<List<BlockedPerson>>> loadBlocked() => _load(
    (_) => _client
        .from('friend_blocks')
        .select('blocked_id, blocked_name')
        .order('created_at', ascending: true),
    (rows) => [
      for (final row in rows)
        BlockedPerson(
          id: row['blocked_id']! as String,
          name: row['blocked_name']! as String,
        ),
    ],
  );

  @override
  Future<Reply<void>> unblock(String id) =>
      _ask((_) => _client.from('friend_blocks').delete().eq('blocked_id', id));
}
