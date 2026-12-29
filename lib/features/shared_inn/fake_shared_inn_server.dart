import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/domain/balance/shared_inn_balance.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/features/shared_inn/shared_inn_server.dart';

/// A shared inn in memory, for tests and for `--dart-define=FAKE_BACKEND=true`.
/// Every friend who is asked says yes the next time that the app looks.
class FakeSharedInnServer implements SharedInnServer {
  /// Makes every request fail.
  BackendProblem? problem;

  /// Holds every answer back until it completes.
  Future<void>? delay;

  /// Does the work, but loses the answer, once.
  bool losesAnswer = false;

  /// What the next invitation, or the next yes, is refused with.
  InviteResult? nextInvite;
  JoinResult? nextJoin;

  /// Whether friends say yes by themselves.
  bool friendsSayYes = true;

  SharedInn? inn;
  final invitations = <Partner>[];
  final payments = <String>{};
  final nights = <LocalDate, NightEffect>{};

  Future<Reply<T>> _answer<T>(T Function() work) async {
    await delay;
    if (problem case final problem?) return Failed(problem);
    final result = work();
    if (losesAnswer) {
      losesAnswer = false;
      return const Failed(BackendProblem.unreachable);
    }
    return Done(result);
  }

  /// A new inn, as the server opens it.
  static SharedInn fresh(String name, {Partner? partner, int coins = 0}) =>
      SharedInn(
        inn: Inn.fresh(id: 'shared', name: name, seed: 11),
        coins: coins,
        version: 0,
        decorations: const [],
        partner: partner,
      );

  SharedInn _with(
    SharedInn inn, {
    int? coins,
    Partner? partner,
    Partner? invited,
  }) => SharedInn(
    inn: inn.inn,
    coins: coins ?? inn.coins,
    version: inn.version,
    decorations: inn.decorations,
    partner: partner,
    invited: invited,
  );

  @override
  Future<Reply<SharedHouse>> loadHouse() => _answer(() {
    if (inn case SharedInn(:final invited?) && final before
        when friendsSayYes && _askedBefore == invited.id) {
      inn = _with(before, partner: invited);
    }
    _askedBefore = inn?.invited?.id;
    return SharedHouse(inn: inn, invitations: invitations);
  });
  String? _askedBefore;

  @override
  Future<Reply<void>> open(String name) => _answer(() => inn ??= fresh(name));

  @override
  Future<Reply<InviteResult>> invite(String friendId) => _answer(() {
    if (nextInvite case final result?) return result;
    final inn = this.inn;
    if (inn == null) return InviteResult.noInn;
    if (inn.partner != null) return InviteResult.full;
    this.inn = _with(
      inn,
      invited: Partner(id: friendId, name: 'Mina'),
    );
    return InviteResult.invited;
  });

  @override
  Future<Reply<void>> uninvite() => _answer(() {
    inn = _with(inn!, partner: inn!.partner);
  });

  @override
  Future<Reply<void>> decline(String inviterId) => _answer(
    () => invitations.removeWhere((inviter) => inviter.id == inviterId),
  );

  @override
  Future<Reply<JoinResult>> join(String inviterId) => _answer(() {
    if (nextJoin case final result?) return result;
    final index = invitations.indexWhere((from) => from.id == inviterId);
    if (index < 0) return JoinResult.gone;
    if (inn?.partner != null) return JoinResult.hasPartner;
    final inviter = invitations.removeAt(index);
    inn = fresh(
      '${inviter.name} and you',
      partner: inviter,
      coins: 200 + (inn?.coins ?? 0),
    );
    return JoinResult.joined;
  });

  @override
  Future<Reply<void>> leave() => _answer(() {
    inn = _with(inn!, coins: inn!.coins ~/ 2);
  });

  @override
  Future<Reply<bool>> give(String payment, int coins) => _answer(() {
    final inn = this.inn;
    if (payments.contains(payment)) return true;
    if (inn == null) return false;
    payments.add(payment);
    this.inn = _with(
      inn,
      coins: inn.coins + coins,
      partner: inn.partner,
      invited: inn.invited,
    );
    return true;
  });

  Future<Reply<SaveResult>> _save(
    int version,
    int price,
    SharedInn Function(SharedInn inn) change,
  ) => _answer(() {
    final inn = this.inn;
    if (inn == null) return SaveResult.gone;
    if (inn.version != version) return SaveResult.changed;
    if (inn.coins < price) return SaveResult.notEnoughCoins;
    this.inn = change(inn);
    return SaveResult.saved;
  });

  @override
  Future<Reply<SaveResult>> saveArea(int version, int price, Area area) =>
      _save(version, price, (inn) => inn.change(price: price, area: area));

  @override
  Future<Reply<SaveResult>> savePiece(
    int version,
    int price,
    OwnedDecoration piece,
  ) => _save(version, price, (inn) => inn.change(price: price, piece: piece));

  @override
  Future<Reply<bool>> addNight(LocalDate date, NightEffect effect) =>
      _answer(() {
        final inn = this.inn;
        if (inn == null || nights.containsKey(date)) return false;
        nights[date] = effect;
        this.inn = _with(
          inn,
          coins: inn.coins + effect.earned,
          partner: inn.partner,
          invited: inn.invited,
        );
        return true;
      });
}
