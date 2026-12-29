import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/remote/account_keeper.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/remote/fake_backend.dart';
import 'package:night_inn/data/remote/remote_providers.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/friends/gift.dart';
import 'package:night_inn/domain/guest/guest.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/features/friends/fake_friends_server.dart';
import 'package:night_inn/features/friends/friends_providers.dart';
import 'package:night_inn/features/friends/friends_server.dart';
import 'package:night_inn/features/guests/guests.dart';

import '../../data/telemetry/fake_telemetry_service.dart';
import '../../domain/support.dart';
import '../../support/app_harness.dart';
import '../guests/support.dart';

/// Mina's inn, a bit further along than a new one.
final minasInn = FriendInn(
  inn: Inn(
    id: 'mina',
    name: 'The Drowsy Owl',
    seed: 5,
    areas: [
      Area(AreaId.lobby, level: 2),
      Area(AreaId.bedrooms),
      Area(AreaId.kitchen, damage: 30),
    ],
  ),
  decorations: const [
    OwnedDecoration(
      id: '0',
      decorationId: 'armchair_wine',
      placement: Placement(area: AreaId.lobby, x: 1, y: 4),
    ),
  ],
  guestIds: const ['barnaby_sheet', 'sir_rustleby'],
);

Gift gift(GiftKind kind, String contentId, {String id = 'g1'}) =>
    Gift(id: id, senderId: 'mina', kind: kind, contentId: contentId);

FakeFriendsServer serverWithMina() => FakeFriendsServer()
  ..friends.add(Friend(id: 'mina', name: 'Mina', innName: 'The Drowsy Owl'))
  ..inns['mina'] = minasInn;

/// An app with an inn, whose user is a guest unless [email] is given.
Future<ProviderContainer> friendsContainer(
  FakeFriendsServer server, {
  bool hasBackend = true,
  bool isSignedIn = true,
  bool hasAcceptedRules = true,
  String? email,
  int coins = 0,
  Iterable<String> met = const [],
  Inn? inn,
  List<RouteBase> routes = const [],
  FakeTelemetryService<AnalyticsEvent>? analytics,
  List<Override> overrides = const [],
  DateTime Function()? now,
}) async {
  final backend = FakeBackend();
  if (isSignedIn) backend.account = Account(id: 'me', email: email);
  final container = await createTestContainer(
    now: now,
    routes: routes,
    startup: [if (routes.isNotEmpty) accountKeeperProvider],
    preferences: {
      if (hasAcceptedRules) 'friends.accepted_rules': 1,
      'telemetry.usage': analytics != null,
      if (email != null) 'sync.owner': 'me',
      if (!isSignedIn) 'account.signed_out': true,
    },
    overrides: [
      timeZoneProvider.overrideWithValue(utcZone),
      guestCatalogProvider.overrideWith((_) => testCatalog),
      if (hasBackend) backendProvider.overrideWith((_) => backend),
      friendsServerProvider.overrideWithValue(hasBackend ? server : null),
      if (analytics != null)
        analyticsServiceProvider.overrideWithValue(analytics),
      ...overrides,
    ],
  );
  await container.read(innRepositoryProvider).create(inn ?? newInn());
  final at = DateTime.utc(2026, 12, 20);
  if (coins > 0) {
    await container
        .read(walletRepositoryProvider)
        .pay(
          CoinEntry(
            id: 'start',
            amount: coins,
            reason: CoinReason.night,
            at: at,
          ),
        );
  }
  await container
      .read(guestBookRepositoryProvider)
      .change(
        (book) => met.fold(
          book,
          (book, id) => book.welcome(id, LocalDate(2026, 12, 1)),
        ),
      );
  return container;
}

extension FriendsContainer on ProviderContainer {
  Future<int> coins() async =>
      (await read(walletRepositoryProvider).load()).coins;
  Future<GuestBook> book() => read(guestBookRepositoryProvider).load();
  Future<Inn> inn() async => (await read(innRepositoryProvider).load())!;
  Future<List<OwnedDecoration>> decorations() =>
      read(decorationRepositoryProvider).load();
}
