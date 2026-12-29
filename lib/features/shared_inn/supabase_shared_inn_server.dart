import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/remote/saved_game.dart';
import 'package:night_inn/domain/balance/shared_inn_balance.dart';
import 'package:night_inn/domain/core/seeded_random.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/features/friends/friends.dart';
import 'package:night_inn/features/shared_inn/shared_inn_server.dart';

typedef _Row = Map<String, Object?>;

/// The real server. supabase/README.md describes the tables and functions.
final class SupabaseSharedInnServer extends SupabaseReader
    implements SharedInnServer {
  new(super.client, {super.patience});

  @override
  Future<Reply<SharedHouse>> loadHouse() => load(
    (me) async => (
      me,
      // Both at once. The access rules leave only what is the user's own.
      await Future.wait<List<_Row>>([
        client
            .from('shared_inns')
            .select(
              'id, name, coins, version, '
              'shared_inn_members(user_id, profiles(display_name)), '
              'shared_inn_areas(area, level, damage), '
              'shared_inn_decorations(id, decoration_id, area, x, y)',
            ),
        client
            .from('shared_inn_invitations')
            .select(
              'inviter_id, invited_id, '
              'inviter:profiles!shared_inn_invitations_inviter_id_fkey'
              '(display_name), '
              'invited:profiles!shared_inn_invitations_invited_id_fkey'
              '(display_name)',
            )
            .order('inviter_id', ascending: true),
      ]),
    ),
    (answer) {
      final (me, [inns, invitations]) = answer;
      Partner? invited;
      final inviters = <Partner>[];
      for (final row in invitations) {
        if (row['inviter_id'] == me) {
          invited = _person(row['invited_id'], row['invited']);
        } else if (_person(row['inviter_id'], row['inviter'])
            case final inviter?) {
          inviters.add(inviter);
        }
      }
      return SharedHouse(
        inn: inns.isEmpty ? null : _inn(inns.single, me, invited),
        invitations: inviters,
      );
    },
  );

  static SharedInn _inn(_Row row, String me, Partner? invited) {
    final id = row['id']! as String;
    final partners = [
      for (final member in _rows(row['shared_inn_members']))
        if (member['user_id'] != me)
          ?_person(member['user_id'], member['profiles']),
    ];
    return SharedInn(
      inn: Inn(
        id: id,
        name: shortName(row['name']! as String),
        // Both partners see the same guests in the same places.
        seed: SeededRandom.from(id.codeUnits).nextInt(1 << 31),
        areas: [
          for (final area in _rows(row['shared_inn_areas']))
            // Null for one from a newer version of the app.
            if (AreaId.values.asNameMap()[area['area']] case final id?)
              Area(
                id,
                level: area['level']! as int,
                damage: area['damage']! as int,
              ),
        ],
      ),
      coins: row['coins']! as int,
      version: row['version']! as int,
      decorations: [
        for (final piece in _rows(row['shared_inn_decorations']))
          ?_decoration(piece),
      ]..sort((a, b) => a.id.compareTo(b.id)),
      partner: partners.firstOrNull,
      invited: invited,
    );
  }

  /// Null for one that stands in a room which this version of the app lacks.
  static OwnedDecoration? _decoration(_Row row) {
    final area = AreaId.values.asNameMap()[row['area']];
    if (area == null && row['area'] != null) return null;
    return OwnedDecoration(
      id: row['id']! as String,
      decorationId: row['decoration_id']! as String,
      placement: area == null
          ? null
          : Placement(area: area, x: row['x']! as int, y: row['y']! as int),
    );
  }

  static Partner? _person(Object? id, Object? profile) => switch (profile) {
    {'display_name': final String name} => Partner(
      id: id! as String,
      name: name,
    ),
    // Blocked or deleted a moment ago.
    _ => null,
  };

  static List<_Row> _rows(Object? list) =>
      (list! as List<Object?>).cast<_Row>().toList();

  @override
  Future<Reply<void>> open(String name) => ask(
    (_) =>
        client.rpc<void>('open_shared_inn', params: {'name': cleanName(name)}),
  );

  @override
  Future<Reply<InviteResult>> invite(String friendId) => load(
    (_) => client.rpc<String>('invite_partner', params: {'friend': friendId}),
    (result) => switch (result) {
      'invited' => InviteResult.invited,
      'not_friends' => InviteResult.notFriends,
      'no_inn' => InviteResult.noInn,
      'full' => InviteResult.full,
      'too_many_tries' => InviteResult.tooManyTries,
      _ => throw const FormatException('Not a result'),
    },
  );

  @override
  Future<Reply<void>> uninvite() => ask(
    (me) => client.from('shared_inn_invitations').delete().eq('inviter_id', me),
  );

  @override
  Future<Reply<void>> decline(String inviterId) => ask(
    (me) => client
        .from('shared_inn_invitations')
        .delete()
        .eq('inviter_id', inviterId)
        .eq('invited_id', me),
  );

  @override
  Future<Reply<JoinResult>> join(String inviterId) => load(
    (_) =>
        client.rpc<String>('join_shared_inn', params: {'inviter': inviterId}),
    (result) => switch (result) {
      'joined' => JoinResult.joined,
      'gone' => JoinResult.gone,
      'has_partner' => JoinResult.hasPartner,
      _ => throw const FormatException('Not a result'),
    },
  );

  @override
  Future<Reply<void>> leave() => ask((_) => client.rpc<void>('leave_partner'));

  @override
  Future<Reply<bool>> give(String payment, int coins) => ask(
    (_) => client.rpc<bool>(
      'give_shared_coins',
      params: {'payment': payment, 'amount': coins},
    ),
  );

  @override
  Future<Reply<SaveResult>> saveArea(int version, int price, Area area) => load(
    (_) => client.rpc<String>(
      'save_shared_area',
      params: {
        'seen_version': version,
        'price': price,
        'area_id': area.id.name,
        'new_level': area.level,
        'new_damage': area.damage,
      },
    ),
    _saved,
  );

  @override
  Future<Reply<SaveResult>> savePiece(
    int version,
    int price,
    OwnedDecoration piece,
  ) => load(
    (_) => client.rpc<String>(
      'save_shared_decoration',
      params: {
        'seen_version': version,
        'price': price,
        'piece': piece.id,
        'decoration': piece.decorationId,
        'in_area': piece.placement?.area.name,
        'at_x': piece.placement?.x,
        'at_y': piece.placement?.y,
      },
    ),
    _saved,
  );

  static SaveResult _saved(String result) => switch (result) {
    'saved' => SaveResult.saved,
    'gone' => SaveResult.gone,
    'changed' => SaveResult.changed,
    'not_enough_coins' => SaveResult.notEnoughCoins,
    _ => throw const FormatException('Not a result'),
  };

  @override
  Future<Reply<bool>> addNight(LocalDate date, NightEffect effect) => ask(
    (_) => client.rpc<bool>(
      'add_shared_night',
      params: {
        'night_of': '$date',
        'earned': effect.earned,
        'mended': effect.mended,
        'broken': effect.broken,
      },
    ),
  );
}
