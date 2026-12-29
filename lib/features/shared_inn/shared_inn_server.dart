import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/domain/balance/shared_inn_balance.dart';
import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/features/friends/friends.dart';

/// What came of asking a friend. The names are those of the server, in camel
/// case.
enum InviteResult { invited, notFriends, noInn, full, tooManyTries }

/// What came of saying yes.
enum JoinResult { joined, gone, hasPartner }

/// What came of a change to the inn. Only [saved] changed anything.
enum SaveResult {
  saved,

  /// The user has no shared inn.
  gone,

  /// The inn is not as the user saw it.
  changed,
  notEnoughCoins,
}

/// Someone to run an inn with.
final class Partner extends Value {
  new({required this.id, required String name}) : name = shortName(name);

  final String id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}

/// The inn that the user runs with a friend, or waits for one in.
final class SharedInn extends Value {
  new({
    required this.inn,
    required this.coins,
    required this.version,
    required Iterable<OwnedDecoration> decorations,
    this.partner,
    this.invited,
  }) : decorations = List.unmodifiable(decorations);

  final Inn inn;
  final int coins;

  /// Goes up with every change that the user has to know of before they make
  /// one of their own.
  final int version;

  /// Also those in storage.
  final List<OwnedDecoration> decorations;

  /// Null while the user is alone in it.
  final Partner? partner;

  /// The friend who has not answered yet.
  final Partner? invited;

  /// After the user paid [price] for a change.
  SharedInn change({required int price, Area? area, OwnedDecoration? piece}) =>
      SharedInn(
        inn: area == null
            ? inn
            : Inn(
                id: inn.id,
                name: inn.name,
                seed: inn.seed,
                areas: {...inn.areas, area.id: area}.values,
              ),
        coins: coins - price,
        version: version + 1,
        decorations: [
          for (final other in decorations)
            if (other.id != piece?.id) other,
          ?piece,
        ],
        partner: partner,
        invited: invited,
      );

  @override
  List<Object?> get props => [
    inn,
    coins,
    version,
    decorations,
    partner,
    invited,
  ];
}

/// What the user shares, and with whom they could.
final class SharedHouse extends Value {
  new({this.inn, Iterable<Partner> invitations = const []})
    : invitations = List.unmodifiable(invitations);

  /// Null until the user opens one or joins a friend.
  final SharedInn? inn;

  /// The friends who ask the user to join them.
  final List<Partner> invitations;

  @override
  List<Object?> get props => [inn, invitations];
}

/// Everything about the shared inn that needs the server. All of it is for the
/// user who is signed in.
abstract interface class SharedInnServer {
  Future<Reply<SharedHouse>> loadHouse();

  /// Opens an inn that waits for a partner. Does nothing if there is one.
  Future<Reply<void>> open(String name);

  /// Asks a friend, in place of whoever was asked before.
  Future<Reply<InviteResult>> invite(String friendId);

  /// Takes back what [invite] did.
  Future<Reply<void>> uninvite();
  Future<Reply<void>> decline(String inviterId);
  Future<Reply<JoinResult>> join(String inviterId);

  /// Moves the user to a copy of the inn, with half of the coins.
  Future<Reply<void>> leave();

  /// Puts coins into the shared purse, once for each [payment]. Returns false
  /// without a shared inn.
  Future<Reply<bool>> give(String payment, int coins);

  /// Opens, upgrades or repairs a room. [version] is that of the inn which the
  /// user saw.
  Future<Reply<SaveResult>> saveArea(int version, int price, Area area);

  /// Adds or moves a decoration.
  Future<Reply<SaveResult>> savePiece(
    int version,
    int price,
    OwnedDecoration piece,
  );

  /// Tells what a night of the user did, once for each date. Returns whether it
  /// counted now.
  Future<Reply<bool>> addNight(LocalDate date, NightEffect effect);
}
