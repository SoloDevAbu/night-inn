import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/remote/account_keeper.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/remote/remote_providers.dart';
import 'package:night_inn/data/remote/supabase_backend.dart';
import 'package:night_inn/domain/balance/challenge_balance.dart';
import 'package:night_inn/domain/balance/friend_balance.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/domain/friends/friend_rules.dart';
import 'package:night_inn/domain/friends/gift.dart';
import 'package:night_inn/domain/inn/attack_rules.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/night/night_score.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/features/arrivals/arrivals.dart';
import 'package:night_inn/features/challenges/challenges_providers.dart';
import 'package:night_inn/features/challenges/challenges_server.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/friends/friends.dart';
import 'package:night_inn/features/friends/gift_exchange.dart';
import 'package:night_inn/features/guests/guests.dart';
import 'package:night_inn/features/morning/sleep_stats.dart';
import 'package:night_inn/features/morning/story_server.dart';
import 'package:night_inn/features/shared_inn/shared_inn_providers.dart';
import 'package:night_inn/features/shared_inn/shared_inn_server.dart';
import 'package:night_inn/features/shared_inn/shared_payments.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

import '../support/app_harness.dart';

/// What players do together, with whole apps on a real local Supabase. The
/// other tests stand in for one of the two sides, so only this one notices when
/// the app and the server do not understand each other.
///
/// It is not called `_test`, because it needs a server. With one running, as in
/// supabase/README.md, and API_URL, PUBLISHABLE_KEY and MAILPIT_URL from
/// `supabase status --output env` in the environment:
///
/// ```sh
/// flutter test test/journeys/on_server.dart
/// ```
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  // The binding answers every request with status 400 otherwise.
  HttpOverrides.global = null;
  // Each phone has its own.
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  final errors = <FlutterErrorDetails>[];
  late FlutterExceptionHandler? usual;
  setUp(() {
    errors.clear();
    usual = FlutterError.onError;
    // Where the app reports what goes wrong without a screen.
    FlutterError.onError = errors.add;
  });
  tearDown(() {
    FlutterError.onError = usual;
    expect(errors, isEmpty);
  });

  test('friends visit, send gifts, and part', () async {
    final (ann, bob) = await _friends();

    // Bob's inn, as his app has sent it by itself.
    await bob
        .read(innRepositoryProvider)
        .change((inn) => inn.rename('Bat Towers').hurt(AreaId.lobby, 30));
    final visit = await _waitFor(
      () async => _value(await ann.friends.loadInn(bob.me)),
      (visit) => visit?.inn.name == 'Bat Towers',
    );
    expect(visit!.inn.areas[AreaId.lobby]!.damage, 30);

    final decorations = await bob.read(decorationCatalogProvider.future);
    final guests = await bob.read(guestCatalogProvider.future);
    final open = (await bob.inn()).areas.keys.toSet();
    final present = decorations.items.firstWhere(
      (item) => FriendRules.canGive(item.decoration, openAreas: open),
    );
    final guest = guests.profiles.firstWhere(
      (profile) => FriendRules.canVisit(profile.guest, openAreas: open),
    );
    final price = present.decoration.price;
    await ann.earn(price);
    final gifts = ann.read(giftExchangeProvider)!;
    for (final (kind, content) in [
      (GiftKind.present, present.id),
      (GiftKind.guest, guest.guest.id),
      (GiftKind.prank, FriendRules.prankId(MonsterKind.values.first)),
      (GiftKind.repair, AreaId.lobby.name),
    ]) {
      final cost = kind == GiftKind.present ? price : 0;
      expect(
        await gifts.send(bob.me, kind, content, price: cost),
        SendResult.sent,
        reason: kind.name,
      );
      expect(await gifts.send(bob.me, kind, content), SendResult.alreadySent);
    }
    expect(await ann.coins(), 0);

    final exchange = bob.read(giftExchangeProvider)!;
    final waiting = _value(await exchange.load());
    expect(waiting.map((gift) => gift.kind), unorderedEquals(GiftKind.values));
    // Twice, as after a double tap.
    for (final gift in [...waiting, ...waiting]) {
      await exchange.open(gift, decorations: decorations, guests: guests);
    }
    expect(
      await bob.coins(),
      GiftKind.values.map(FriendBalance.coins).reduce((a, b) => a + b),
    );
    expect(
      (await bob.inn()).areas[AreaId.lobby]!.damage,
      30 - FriendBalance.repairPoints,
    );
    final owned = await bob.read(decorationRepositoryProvider).load();
    expect(owned.single.decorationId, present.id);
    final book = await bob.read(guestBookRepositoryProvider).load();
    expect(book.entries.keys, [guest.guest.id]);
    await _waitFor(
      () async => _value(await bob.friends.loadGifts()),
      (gifts) => gifts.isEmpty,
    );

    // Whoever is blocked is gone on both phones and cannot come back.
    final code = _value(await bob.friends.loadCode()).code;
    _value(await bob.friends.block(ann.me, reason: ReportReason.other));
    for (final phone in [ann, bob]) {
      expect(_value(await phone.friends.loadFriends()), isEmpty);
    }
    expect(
      await gifts.send(bob.me, GiftKind.prank, 'scroll_goblin'),
      SendResult.refused,
    );
    expect(_value(await ann.friends.addFriend(code)), isNot(AddResult.added));
    expect(await ann.friends.loadInn(bob.me), isNot(isA<Done<FriendInn>>()));
  });

  test('someone who left can still be blocked', () async {
    final (ann, bob) = await _friends();
    final code = _value(await ann.friends.loadCode()).code;
    _value(await bob.friends.removeFriend(ann.me));
    final past = _value(await ann.friends.loadPastPeople());
    expect((past.single.id, past.single.name), (bob.me, 'Bob'));

    _value(await ann.friends.block(bob.me, reason: ReportReason.harassment));
    expect(_value(await ann.friends.loadBlocked()).single.id, bob.me);
    expect(_value(await bob.friends.addFriend(code)), isNot(AddResult.added));
  });

  test('partners run an inn together, and split it', () async {
    final (ann, bob) = await _friends();
    _value(await ann.shared.open('Our Inn'));
    expect(_value(await ann.shared.invite(bob.me)), InviteResult.invited);
    final asked = _value(await bob.shared.loadHouse());
    expect(asked.invitations.single.id, ann.me);
    expect(_value(await bob.shared.join(ann.me)), JoinResult.joined);

    for (final phone in [ann, bob]) {
      phone.listen(sharedHouseProvider, (_, _) {});
      await phone.earn(250);
      final payments = phone.read(sharedPaymentsProvider)!;
      expect(await payments.give(phone.me, 250), GiveResult.given);
      expect(await phone.coins(), 0);
    }
    Future<SharedInn> look(ProviderContainer phone) async {
      phone.invalidate(sharedHouseProvider);
      return _value(await phone.read(sharedHouseProvider.future)).inn!;
    }

    final before = await look(ann);
    expect(before.coins, 500);
    expect(before.partner!.id, bob.me);
    // Both have the same inn on the screen, and Ann is faster.
    final lobby = (await look(bob)).inn.areas[AreaId.lobby]!;
    final build = ann.read(sharedBuilderProvider)!;
    expect(await build.upgrade(lobby), BuildResult.done);
    expect(
      await bob.read(sharedBuilderProvider)!.upgrade(lobby),
      BuildResult.notPossible,
    );
    final built = await look(bob);
    expect(built.inn.areas[AreaId.lobby]!.level, 2);
    expect(built.coins, lessThan(500));

    // A night of Bob's reaches it without a tap.
    await bob.sleepWell();
    final paid = await _waitFor(
      () async => _value(await ann.shared.loadHouse()).inn!,
      (inn) => inn.coins > built.coins,
    );

    _value(await bob.shared.leave());
    for (final phone in [ann, bob]) {
      final half = _value(await phone.shared.loadHouse()).inn!;
      expect(half.partner, isNull);
      expect(half.inn.areas, paid.inn.areas);
      expect(
        half.coins,
        inInclusiveRange(paid.coins ~/ 2, paid.coins ~/ 2 + 1),
      );
    }
  });

  test('a group takes on a challenge', () async {
    final (ann, bob) = await _friends();
    expect(
      _value(await ann.challenges.create('Night Owls')),
      GroupResult.created,
    );
    Future<ChallengeGroup> look(ProviderContainer phone) async =>
        _value(await phone.read(challengeSyncProvider)!.load(phone.me)).single;
    final group = await look(ann);
    final code = _value(await ann.challenges.loadCode(group.id)).code;
    expect(_value(await bob.challenges.join(code)), GroupResult.joined);
    expect(_value(await bob.challenges.join(code)), GroupResult.alreadyIn);

    await bob.sleepWell();
    final sync = ann.read(challengeSyncProvider)!;
    expect((await look(bob)).challengeOf(sync.week)!.nights, {bob.me: 1});
    final seen = await look(ann);
    expect(seen.members.map((member) => member.id), {ann.me, bob.me});
    var challenge = seen.challengeOf(sync.week)!;
    expect(challenge.nights, {bob.me: 1});
    expect(challenge.isWon, isFalse);

    // The rest of the week, without waiting for it.
    for (final phone in [ann, bob]) {
      _value(await phone.challenges.sendNights(group.id, sync.week, 7));
    }
    challenge = (await look(ann)).challengeOf(sync.week)!;
    expect(challenge.isWon, isTrue);
    for (var i = 0; i < 2; i++) {
      expect(await sync.collect(group, challenge, ann.me), i == 0);
    }
    expect(await ann.coins(), ChallengeBalance.reward);
  });

  test('an inn moves to a new phone with an email', () async {
    final old = await _phone();
    await old.earn(77);
    await old
        .read(innRepositoryProvider)
        .change((inn) => inn.rename('Bat Towers'));
    final email = 'ann-${const Uuid().v4()}@example.com';
    final keeper = old.read(accountKeeperProvider.notifier);
    final guest = old.me;
    expect(await keeper.requestCode(email), isNull);
    expect(await keeper.confirmCode('000000'), BackendProblem.wrongCode);
    expect(await keeper.confirmCode(await _codeFor(email)), isNull);
    expect(
      old.read(accountKeeperProvider),
      SignedIn(Account(id: guest, email: email)),
    );
    old.listen(isSavedOnlineProvider, (_, _) {});
    await _waitFor(
      () async => old.read(isSavedOnlineProvider).value,
      (isSaved) => isSaved ?? false,
    );

    final next = await _phone();
    final mover = next.read(accountKeeperProvider.notifier);
    expect(await mover.requestCode(email), isNull);
    expect(await mover.confirmCode(await _codeFor(email)), isNull);
    expect(next.read(accountKeeperProvider), isA<ChoosingInn>());
    expect(await mover.bringBackInn(), isNull);
    expect((await next.inn()).name, 'Bat Towers');
    expect(await next.coins(), 77);
    expect(next.me, guest);

    // The old phone keeps its inn, but cannot write to the account any more.
    await old.earn(1);
    await _waitFor(
      () async => old.read(accountKeeperProvider),
      (state) => state is Guest && state.wasSignedOut,
    );
    expect(await old.coins(), 78);

    expect(await mover.deleteAccount(), isNull);
    expect(next.read(accountKeeperProvider), const Guest());
    expect((await next.inn()).name, 'Bat Towers');
  });

  test('the AI tells the story of a night', () async {
    // In place of the real AI. The function on the server asks at this address.
    final ai = await HttpServer.bind(InternetAddress.anyIPv4, 8787);
    addTearDown(() => ai.close(force: true));
    final questions = <String>[];
    ai.listen((request) async {
      questions.add(await utf8.decodeStream(request));
      request.response.headers.contentType = ContentType.json;
      request.response.write(
        jsonEncode({
          'id': 'msg_1',
          'type': 'message',
          'role': 'assistant',
          'model': 'fake',
          'content': [
            {'type': 'text', 'text': 'The kettle says hello.'},
          ],
          'stop_reason': 'end_turn',
          'stop_sequence': null,
          'usage': {'input_tokens': 1, 'output_tokens': 1},
        }),
      );
      await request.response.close();
    });

    final phone = await _phone();
    final client = (await phone.read(supabaseClientProvider.future))!;
    final server = SupabaseStoryServer(client);
    final story = await server.write(
      const SleepStats(
        grade: NightGrade.good,
        minutesAsleep: 431,
        minutesPlanned: 480,
        minutesLate: 12,
        slips: 1,
        streak: 4,
      ),
    );
    expect(story, 'The kettle says hello.');
    expect(questions, hasLength(1));
    expect(questions.single, isNot(contains(phone.me)));
    expect(await server.report(story!), isTrue);
  });
}

String _setting(String name) =>
    Platform.environment[name] ??
    (throw StateError('Set $name, see the comment on main()'));

/// The app on a phone of its own, signed in as a new guest.
Future<ProviderContainer> _phone() async {
  final client = SupabaseClient(
    _setting('API_URL'),
    _setting('PUBLISHABLE_KEY'),
    authOptions: const AuthClientOptions(
      authFlowType: AuthFlowType.implicit,
      autoRefreshToken: false,
    ),
  );
  addTearDown(client.dispose);
  final phone = await createTestContainer(
    now: DateTime.timestamp,
    newId: const Uuid().v4,
    overrides: [
      supabaseClientProvider.overrideWith((_) => client),
      backendProvider.overrideWith((_) => SupabaseBackend(client)),
    ],
  );
  await _waitFor(
    () async => phone.read(friendsUserProvider),
    (user) => user != null,
  );
  await _waitFor(phone.read(innRepositoryProvider).load, (inn) => inn != null);
  return phone;
}

Future<(ProviderContainer, ProviderContainer)> _friends() async {
  final (ann, bob) = (await _phone(), await _phone());
  _value(await ann.friends.rename('Ann'));
  _value(await bob.friends.rename('Bob'));
  final code = _value(await ann.friends.loadCode()).code;
  expect(_value(await bob.friends.addFriend(code)), AddResult.added);
  expect(_value(await ann.friends.loadFriends()).single.name, 'Bob');
  expect(_value(await bob.friends.loadFriends()).single.name, 'Ann');
  return (ann, bob);
}

extension on ProviderContainer {
  String get me => read(friendsUserProvider)!.id;
  FriendsServer get friends => read(friendsServerProvider)!;
  SharedInnServer get shared => read(sharedInnServerProvider)!;
  ChallengesServer get challenges => read(challengesServerProvider)!;

  Future<Inn> inn() async => (await read(innRepositoryProvider).load())!;
  Future<int> coins() async =>
      (await read(walletRepositoryProvider).load()).coins;

  Future<void> earn(int coins) => read(walletRepositoryProvider).pay(
    CoinEntry(
      id: const Uuid().v4(),
      amount: coins,
      reason: CoinReason.night,
      at: DateTime.timestamp(),
    ),
  );

  /// A perfect night that ended an hour ago. Its date is today, so that it
  /// belongs to this week on a Monday too.
  Future<void> sleepWell() async {
    final now = DateTime.timestamp();
    final bedtime = now.subtract(const Duration(hours: 9));
    final wakeTime = now.subtract(const Duration(hours: 1));
    final zone = read(timeZoneProvider);
    final night = Night.open(
      id: const Uuid().v4(),
      plan: PlannedNight(
        date: zone.dateAt(now),
        bedtime: bedtime,
        wakeTime: wakeTime,
        bedtimeOffset: zone.offsetAt(bedtime),
        wakeOffset: zone.offsetAt(wakeTime),
      ),
      at: bedtime,
    );
    final nights = read(nightRepositoryProvider);
    await nights.open(night);
    await nights.change(night.id, (night) => night.close(wakeTime));
    await read(nightSettlerProvider.notifier).settle();
    expect((await nights.load(night.id))!.result!.grade.isGood, isTrue);
  }
}

T _value<T>(Reply<T> reply) => switch (reply) {
  Done(:final value) => value,
  Failed(:final problem, :final code) => throw TestFailure(
    'The server said ${problem.name} ($code)',
  ),
};

/// The app sends most things by itself, a few seconds later.
Future<T> _waitFor<T>(
  Future<T> Function() load,
  bool Function(T value) isRight,
) async {
  final deadline = DateTime.timestamp().add(const Duration(seconds: 20));
  while (true) {
    final value = await load();
    if (isRight(value)) return value;
    if (DateTime.timestamp().isAfter(deadline)) fail('Still $value');
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }
}

/// Reads the newest email to [email], as the user would.
Future<String> _codeFor(String email) async {
  final mailbox = Uri.parse(_setting('MAILPIT_URL'));
  final client = HttpClient();
  Future<Object?> read(String path, [Map<String, String>? query]) async {
    final uri = mailbox.replace(path: path, queryParameters: query);
    final response = await (await client.getUrl(uri)).close();
    return jsonDecode(await utf8.decodeStream(response));
  }

  try {
    final found = await _waitFor(
      () async =>
          switch (await read('/api/v1/search', {'query': 'to:"$email"'})) {
            {'messages': [{'ID': final String id}, ...]} => id,
            _ => null,
          },
      (found) => found != null,
    );
    final message = await read('/api/v1/message/$found');
    final text = (message! as Map<String, Object?>)['Text']! as String;
    return RegExp(r'\b\d{6}\b').firstMatch(text)![0]!;
  } finally {
    client.close();
  }
}
