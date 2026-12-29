import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/remote/saved_game.dart';
import 'package:night_inn/domain/friends/gift.dart';
import 'package:night_inn/features/friends/friends_server.dart';
import 'package:night_inn/features/friends/supabase_reader.dart';

/// The real server. supabase/README.md describes the tables and functions.
final class SupabaseFriendsServer extends SupabaseReader
    implements FriendsServer {
  new(super.client, {super.patience});

  @override
  Future<Reply<String>> loadName() => load(
    (me) =>
        client.from('profiles').select('display_name').eq('id', me).single(),
    (row) => row['display_name']! as String,
  );

  @override
  Future<Reply<void>> rename(String name) => ask(
    (me) => client
        .from('profiles')
        .update({'display_name': cleanName(name)})
        .eq('id', me),
  );

  @override
  Future<Reply<FriendCode>> loadCode({bool renew = false}) => load(
    (_) => client.rpc<List<Object?>>('friend_code', params: {'renew': renew}),
    FriendCode.parse,
  );

  @override
  Future<Reply<AddResult>> addFriend(String code) => load(
    (_) => client.rpc<String>('add_friend', params: {'code': code}),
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
  Future<Reply<List<Friend>>> loadFriends() => load(
    (_) => client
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
  Future<Reply<void>> removeFriend(String id) => ask(
    // The two ids are stored in order, so one of these pairs exists.
    (me) => client
        .from('friendships')
        .delete()
        .or(
          'and(user_a.eq.$me,user_b.eq.$id),and(user_a.eq.$id,user_b.eq.$me)',
        ),
  );

  @override
  Future<Reply<FriendInn?>> loadInn(String friendId) => load(
    (_) => client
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
  }) => ask(
    (me) => client.from('gifts').insert({
      'id': id,
      'sender_id': me,
      'recipient_id': friendId,
      'kind': kind.name,
      'content_id': contentId,
    }),
  );

  @override
  Future<Reply<List<Gift>>> loadGifts() => load(
    (me) => client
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
  Future<Reply<void>> markOpened(Iterable<String> giftIds) => ask(
    (_) => client
        .from('gifts')
        // The server puts in its own time.
        .update({'opened_at': 'now'})
        .inFilter('id', giftIds.toList()),
  );

  @override
  Future<Reply<void>> block(String id, {ReportReason? reason}) => ask(
    (_) => client.rpc<void>(
      'block_person',
      params: {'person': id, 'report_reason': reason?.name},
    ),
  );

  @override
  Future<Reply<List<PastPerson>>> loadPastPeople() => load(
    (_) => client.rpc<List<Object?>>('past_people'),
    (rows) => [
      for (final row in rows.cast<Map<String, Object?>>())
        PastPerson(
          id: row['id']! as String,
          name: row['display_name']! as String,
          innName: row['inn_name'] as String?,
        ),
    ],
  );

  @override
  Future<Reply<List<BlockedPerson>>> loadBlocked() => load(
    (_) => client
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
      ask((_) => client.from('friend_blocks').delete().eq('blocked_id', id));
}
