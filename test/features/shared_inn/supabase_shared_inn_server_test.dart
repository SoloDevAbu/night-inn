import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/features/shared_inn/shared_inn_server.dart';
import 'package:night_inn/features/shared_inn/supabase_shared_inn_server.dart';

import '../friends/rest_server.dart';
import 'support.dart';

/// The answers were copied from a local Supabase.
void main() {
  const inns = 'GET /rest/v1/shared_inns';
  const invitations = 'GET /rest/v1/shared_inn_invitations';
  late RestServer server;
  late SupabaseSharedInnServer shared;
  setUp(() async {
    server = await RestServer.start();
    shared = SupabaseSharedInnServer(
      server.client,
      patience: const Duration(seconds: 2),
    );
  });

  T value<T>(Reply<T> reply) => (reply as Done<T>).value;

  Map<String, Object?> invitation(String from, String to) => {
    'inviter_id': from,
    'invited_id': to,
    'inviter': {'display_name': from == 'me' ? 'Ann' : 'Mina'},
    'invited': {'display_name': to == 'me' ? 'Ann' : 'Mina'},
  };

  Map<String, Object?> innRow({
    List<Map<String, Object?>> pieces = const [],
    List<Map<String, Object?>> areas = const [],
  }) => {
    'id': '9d519ac7-8348-4272-b609-766bd39cfde7',
    'name': 'W' * 200,
    'coins': 461,
    'version': 7,
    'shared_inn_members': [
      {
        'user_id': 'me',
        'profiles': {'display_name': 'Ann'},
      },
      {
        'user_id': 'mina',
        'profiles': {'display_name': 'M' * 200},
      },
    ],
    'shared_inn_areas': [
      {'area': 'lobby', 'level': 2, 'damage': 0},
      {'area': 'bedrooms', 'level': 1, 'damage': 30},
      ...areas,
    ],
    'shared_inn_decorations': pieces,
  };

  test('asks nothing while signed out', () async {
    final reply = await shared.loadHouse();
    expect(reply.problem, BackendProblem.signedOut);
    expect(server.requests, isEmpty);
  });

  test('loads the inn', () async {
    await server.signIn();
    server.answers
      ..[inns] = (
        200,
        [
          innRow(
            pieces: [
              {
                'x': 2,
                'y': 4,
                'id': 'lamp',
                'area': 'lobby',
                'decoration_id': 'fish_tank',
              },
              {
                'x': null,
                'y': null,
                'id': 'clock',
                'area': null,
                'decoration_id': 'clock',
              },
            ],
          ),
        ],
      )
      ..[invitations] = (200, <Object?>[]);
    final house = value(await shared.loadHouse());
    final SharedInn(:inn, :coins, :version, :decorations, :partner) =
        house.inn!;
    // A name must not push anything off the screen.
    expect(inn.name, '${'W' * 24}…');
    expect(partner, Partner(id: 'mina', name: 'M' * 200));
    expect(partner!.name, '${'M' * 24}…');
    expect(inn.areas.values, [
      Area(AreaId.lobby, level: 2),
      Area(AreaId.bedrooms, damage: 30),
    ]);
    expect((coins, version), (461, 7));
    expect(decorations, const [
      OwnedDecoration(id: 'clock', decorationId: 'clock'),
      lamp,
    ]);
    // Nobody may see at what time somebody joined.
    for (final request in server.requests) {
      expect('${request.query}', isNot(contains('_at')));
    }
  });

  test('leaves out rooms that only a newer app knows', () async {
    await server.signIn();
    server.answers
      ..[inns] = (
        200,
        [
          innRow(
            areas: [
              {'area': 'casino', 'level': 1, 'damage': 0},
            ],
            pieces: [
              {
                'x': 1,
                'y': 1,
                'id': 'slot',
                'area': 'casino',
                'decoration_id': 'slot_machine',
              },
            ],
          ),
        ],
      )
      ..[invitations] = (200, <Object?>[]);
    final house = value(await shared.loadHouse());
    expect(house.inn!.inn.areas, hasLength(2));
    expect(house.inn!.decorations, isEmpty);
  });

  test('tells invitations from those of the user', () async {
    await server.signIn();
    server.answers
      ..[inns] = (200, [innRow()])
      ..[invitations] = (
        200,
        [invitation('mina', 'me'), invitation('me', 'mina')],
      );
    final house = value(await shared.loadHouse());
    expect(house.inn!.invited, mina);
    expect(house.invitations, [mina]);

    server.answers[inns] = (200, <Object?>[]);
    expect(value(await shared.loadHouse()).inn, isNull);
  });

  test('fails as a whole when one half does', () async {
    await server.signIn();
    server.answers
      ..[inns] = (200, [innRow()])
      ..[invitations] = (503, {'message': 'no'});
    final reply = await shared.loadHouse();
    expect(reply.problem, BackendProblem.unreachable);
  });

  test('sends every change with the version that the user saw', () async {
    await server.signIn();
    server.answers
      ..['POST /rest/v1/rpc/save_shared_area'] = (200, 'saved')
      ..['POST /rest/v1/rpc/save_shared_decoration'] = (200, 'changed');
    expect(
      value(await shared.saveArea(7, 60, Area(AreaId.lobby, level: 2))),
      SaveResult.saved,
    );
    expect(value(await shared.savePiece(8, 0, lamp)), SaveResult.changed);
    await shared.savePiece(8, 0, lamp.store());
    expect(server.requests.map((request) => request.body), [
      {
        'seen_version': 7,
        'price': 60,
        'area_id': 'lobby',
        'new_level': 2,
        'new_damage': 0,
      },
      {
        'seen_version': 8,
        'price': 0,
        'piece': 'lamp',
        'decoration': 'fish_tank',
        'in_area': 'lobby',
        'at_x': 2,
        'at_y': 4,
      },
      {
        'seen_version': 8,
        'price': 0,
        'piece': 'lamp',
        'decoration': 'fish_tank',
        'in_area': null,
        'at_x': null,
        'at_y': null,
      },
    ]);
  });

  test('sends coins and nights', () async {
    await server.signIn();
    server.answers
      ..['POST /rest/v1/rpc/give_shared_coins'] = (200, true)
      ..['POST /rest/v1/rpc/add_shared_night'] = (200, false);
    expect(value(await shared.give('p1', 100)), isTrue);
    final counted = await shared.addNight(LocalDate(2026, 12, 28), (
      earned: 15,
      mended: 10,
      broken: 0,
    ));
    expect(value(counted), isFalse);
    expect(server.requests.map((request) => request.body), [
      {'payment': 'p1', 'amount': 100},
      {'night_of': '2026-12-28', 'earned': 15, 'mended': 10, 'broken': 0},
    ]);
  });

  test('asks, answers and leaves', () async {
    await server.signIn();
    server.answers
      ..['POST /rest/v1/rpc/open_shared_inn'] = (204, null)
      ..['POST /rest/v1/rpc/invite_partner'] = (200, 'too_many_tries')
      ..['POST /rest/v1/rpc/join_shared_inn'] = (200, 'has_partner')
      ..['POST /rest/v1/rpc/leave_partner'] = (204, null)
      ..['DELETE /rest/v1/shared_inn_invitations'] = (204, null);
    expect(await shared.open(' The Inn '), isA<Done<void>>());
    expect(value(await shared.invite('mina')), InviteResult.tooManyTries);
    expect(value(await shared.join('mina')), JoinResult.hasPartner);
    expect(await shared.leave(), isA<Done<void>>());
    expect(await shared.uninvite(), isA<Done<void>>());
    expect(await shared.decline('mina'), isA<Done<void>>());
    expect(server.requests.first.body, {'name': 'The Inn'});
    expect(server.requests[4].query, {'inviter_id': 'eq.me'});
    expect(server.requests[5].query, {
      'inviter_id': 'eq.mina',
      'invited_id': 'eq.me',
    });
  });

  test('an answer that this app does not know is no success', () async {
    await server.signIn();
    server.answers['POST /rest/v1/rpc/join_shared_inn'] = (200, 'maybe');
    final reply = await shared.join('mina');
    expect(reply.problem, BackendProblem.refused);
  });
}
