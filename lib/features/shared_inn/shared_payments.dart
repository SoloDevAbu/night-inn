import 'package:night_inn/data/economy/wallet_repository.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/settings/settings_store.dart';
import 'package:night_inn/domain/core/utc.dart';
import 'package:night_inn/domain/economy/wallet.dart';
import 'package:night_inn/features/shared_inn/shared_inn_server.dart';

/// What came of putting coins into the shared purse.
enum GiveResult {
  given,

  /// Paid, and sent again until the server answers.
  onTheWay,
  notEnoughCoins,

  /// The user has no shared inn. The coins are back in the wallet.
  noInn,
}

/// Takes coins from the wallet on this phone to the purse on the server. They
/// never get lost on the way and never arrive twice, whenever the app or the
/// connection ends.
final class SharedPayments {
  new({
    required this._server,
    required this._settings,
    required this._wallet,
    required this._clock,
    required this._newId,
  });

  /// What may still be on the way: the user, the id and the coins of each.
  static const settingKey = 'shared_inn.payments';

  final SharedInnServer _server;
  final SettingsStore _settings;
  final WalletRepository _wallet;
  final UtcClock _clock;
  final String Function() _newId;

  /// One at a time, or a payment that is being made could look like one that
  /// was given up.
  Future<void> _last = Future.value();

  Future<T> _inTurn<T>(Future<T> Function() work) {
    final result = _last.then((_) => work());
    _last = result.then((_) {}, onError: (_) {});
    return result;
  }

  List<String> get _waiting => switch (_settings.read(settingKey)) {
    final List<Object?> list => list.whereType<String>().toList(),
    _ => const [],
  };

  /// Whether coins of [me] may still be on the way, to the inn or back.
  bool isWaiting(String me) =>
      _waiting.any((entry) => entry.startsWith('$me|'));

  Future<void> _forget(String entry) => _settings.write(settingKey, [
    for (final other in _waiting)
      if (other != entry) other,
  ]);

  static String _paid(String id) => 'shared-$id';
  static String _returned(String id) => 'shared-$id-back';

  Future<GiveResult> give(String me, int coins) => _inTurn(() async {
    final id = _newId();
    final entry = '$me|$id|$coins';
    // Noted down first. If the app ends before the coins are taken, nothing
    // is sent.
    await _settings.write(settingKey, [..._waiting, entry]);
    final result = await _wallet.pay(
      CoinEntry(
        id: _paid(id),
        amount: -coins,
        reason: CoinReason.gift,
        at: _clock(),
      ),
    );
    if (result != PaymentResult.saved) {
      await _forget(entry);
      return GiveResult.notEnoughCoins;
    }
    return await _send(entry, id, coins);
  });

  /// Sends what [me] has paid and the server has not confirmed. Returns whether
  /// any of it arrived.
  Future<bool> deliver(String me) => _inTurn(() async {
    var arrived = false;
    for (final entry in _waiting) {
      if (entry.split('|') case [final user, final id, final amount]
          when user == me) {
        final known = await _wallet.loadKnown([_paid(id), _returned(id)]);
        if (known.contains(_paid(id)) && !known.contains(_returned(id))) {
          final result = await _send(entry, id, int.parse(amount));
          arrived |= result == GiveResult.given;
        } else {
          await _forget(entry);
        }
      }
    }
    return arrived;
  });

  Future<GiveResult> _send(String entry, String id, int coins) async {
    switch (await _server.give(id, coins)) {
      case Failed():
        return GiveResult.onTheWay;
      case Done(value: true):
        await _forget(entry);
        return GiveResult.given;
      case Done():
        await _wallet.pay(
          CoinEntry(
            id: _returned(id),
            amount: coins,
            reason: CoinReason.gift,
            at: _clock(),
          ),
        );
        await _forget(entry);
        return GiveResult.noInn;
    }
  }
}
