import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/remote/outbox_sync.dart';
import 'package:night_inn/data/remote/remote_providers.dart';
import 'package:night_inn/data/remote/saved_game.dart';
import 'package:night_inn/data/remote/saved_game_repository.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/domain/core/value.dart';

/// Whose phone this is, as the screens show it.
sealed class AccountState extends Value {
  const new();
}

/// This build has no server. The game works all the same.
final class NoServer extends AccountState {
  const new();

  @override
  List<Object?> get props => const [];
}

/// No email yet. [account] is null while offline at the first start, and after
/// signing out.
final class Guest extends AccountState {
  const new({this.account, this.request, this.wasSignedOut = false});

  final Account? account;

  /// The code that the user has to type in, if one is on its way.
  final CodeRequest? request;

  /// The backup has stopped without the user asking for it, such as when
  /// another phone took over.
  final bool wasSignedOut;

  @override
  List<Object?> get props => [account, request, wasSignedOut];
}

/// Signed in on this phone, but it is not known yet whether the account has an
/// inn from another phone. Nothing is sent until then.
final class LookingForInn extends AccountState {
  const new(this.account);

  final Account account;

  @override
  List<Object?> get props => [account];
}

/// The account already has an inn, so the user has to pick one of the two.
final class ChoosingInn extends AccountState {
  const new(this.account, this.saved);

  final Account account;

  /// Null if this version of the app cannot read it.
  final SavedGame? saved;

  @override
  List<Object?> get props => [account, saved];
}

/// The phone's inn is backed up to this account.
final class SignedIn extends AccountState {
  const new(this.account);

  final Account account;

  @override
  List<Object?> get props => [account];
}

final accountKeeperProvider = NotifierProvider<AccountKeeper, AccountState>(
  AccountKeeper.new,
);

/// Signs in, and keeps the backup up to date. Runs from the start of the app.
///
/// The phone owns the inn: what is on the phone replaces the backup, never the
/// other way round. The one exception is a phone that joins an account which
/// already has an inn. There the user decides, and until then the phone sends
/// nothing. One account has one phone at a time, or two of them would keep
/// replacing each other's inn.
final class AccountKeeper extends Notifier<AccountState> {
  /// Several changes in a row go out together.
  static const quiet = Duration(seconds: 3);
  static const retryEvery = Duration(minutes: 5);

  static const _ownerKey = 'sync.owner';

  /// Whose changes are in the outbox: an id, and [_member] if it has an email.
  static const _userKey = 'sync.user';
  static const _member = 'member';
  static const _lostKey = 'account.lost';
  static const _signedOutKey = 'account.signed_out';
  static const _requestKey = 'account.code_request';

  /// Call this before the inn on this phone is replaced by an older or an empty
  /// one. It must not replace the backup by itself, so the user is asked which
  /// of the two to keep.
  static Future<void> doubtInn(SettingsStore store) async {
    await store.write(_ownerKey, '');
    await OutboxSync.forgetQueued(store);
  }

  /// Call this when all settings were lost. Nobody knows whether the user had
  /// signed out or deleted the account, so no new one is made for them.
  static Future<void> startSignedOut(SettingsStore store) =>
      store.write(_signedOutKey, true);

  Backend? _maybeBackend;
  Timer? _timer;
  bool _isVisible = true;
  bool _tendIsWaiting = false;
  Future<void> _lastJob = Future.value();

  Backend get _backend => _maybeBackend!;
  SettingsStore get _store => ref.read(settingsStoreProvider);
  SavedGameRepository get _games => ref.read(savedGameRepositoryProvider);
  OutboxSync get _sync => ref.read(outboxSyncProvider);

  @override
  AccountState build() {
    final backend = ref.watch(backendProvider).value;
    _maybeBackend = backend;
    if (backend == null) return const NoServer();

    final accounts = backend.accounts.listen((_) => _tendSoon());
    final games = _games.watch().listen((_) => _tendIn(quiet));
    final lifecycle = AppLifecycleListener(
      onShow: () {
        _isVisible = true;
        _tendSoon();
      },
      // What just changed would otherwise wait until the app is opened again.
      onHide: () {
        _isVisible = false;
        if (_timer?.isActive ?? false) _tendSoon();
      },
    );
    ref.onDispose(() {
      _maybeBackend = null;
      _timer?.cancel();
      lifecycle.dispose();
      unawaited(accounts.cancel());
      unawaited(games.cancel());
    });
    return _stateOf(backend.account);
  }

  AccountState _stateOf(Account? account) {
    if (account == null || account.isGuest) {
      return Guest(
        account: account,
        request: _request,
        wasSignedOut: _store.read(_lostKey) == true,
      );
    }
    return _owns(account) ? SignedIn(account) : LookingForInn(account);
  }

  /// Whether the inn on this phone is the one that belongs to [account].
  /// Nobody else can use a guest's account, so for a guest it always is.
  bool _owns(Account account) =>
      account.isGuest || _store.read(_ownerKey) == account.id;

  CodeRequest? get _request => switch (_store.read(_requestKey)) {
    [final String purpose, final String email] => CodeRequest(
      CodePurpose.values.byName(purpose),
      email,
    ),
    _ => null,
  };

  Future<void> _saveRequest(CodeRequest? request) => _store.write(_requestKey, [
    if (request != null) ...[request.purpose.name, request.email],
  ]);

  /// Runs one job after the other, so that a tap cannot change the account
  /// while a backup is on its way.
  Future<T> _inTurn<T>(Future<T> Function() job) {
    final result = _lastJob.then((_) => job());
    // Whoever waits for the result gets the error. The next job still runs.
    _lastJob = result.then((_) {}, onError: (_, _) {});
    return result;
  }

  /// Completes when everything asked for so far is done.
  @visibleForTesting
  Future<void> get idle => _lastJob;

  void _tendIn(Duration wait) {
    _timer?.cancel();
    // A hidden app must not wake the phone.
    if (_isVisible) _timer = Timer(wait, _tendSoon);
  }

  void _tendSoon() {
    _timer?.cancel();
    if (_tendIsWaiting) return;
    _tendIsWaiting = true;
    unawaited(
      _inTurn(() async {
        _tendIsWaiting = false;
        await _tend();
      }),
    );
  }

  /// Brings everything as far as the connection allows.
  Future<void> _tend() async {
    if (_maybeBackend == null) return;
    if (_backend.account == null && _store.read(_signedOutKey) != true) {
      await _backend.signInAsGuest();
    }
    if (_maybeBackend == null) return;
    var account = _backend.account;
    await _noticeUser(account);
    if (account != null && !_owns(account)) {
      await _lookForInn(account);
      if (_maybeBackend == null) return;
      account = _backend.account;
    } else {
      state = _stateOf(account);
    }

    var isDone = account != null || _store.read(_signedOutKey) == true;
    if (account != null) {
      if (state is ChoosingInn) return;
      isDone = _owns(account) && await _send(account);
      // The server may have just said that another phone took over. The change
      // of account starts the next round.
      if (_backend.account != account) return;
    }
    if (!isDone && _maybeBackend != null) _tendIn(retryEvery);
  }

  /// Forgets what belongs to the last user once there is another one, or none.
  /// The server would refuse it forever.
  Future<void> _noticeUser(Account? account) async {
    final last = _store.read(_userKey);
    final user = [?account?.id, if (account?.isGuest == false) _member];
    if (last is List && listEquals(last, user)) return;
    if (last case [final String id, ...final rest] when id != account?.id) {
      await _sync.reset();
      await _store.write(_ownerKey, '');
      if (rest.contains(_member)) await _store.write(_lostKey, true);
    }
    if (user.contains(_member)) await _store.write(_lostKey, false);
    await _store.write(_userKey, user);
  }

  Future<bool> _send(Account account) async {
    final game = await _games.load();
    if (game != null) await _sync.queue(game, account);
    return await _sync.flush(_backend);
  }

  /// Finds out whether the account has an inn from another phone.
  Future<void> _lookForInn(Account account) async {
    if (state is! ChoosingInn) state = LookingForInn(account);
    switch (await _backend.loadSaves()) {
      case Failed():
        return;
      case Done(value: final saves):
        final saved = _read(saves);
        // Not only the inn: a first backup that was cut short has the rest.
        if (saves.isEmpty || saved != null && saved == await _phoneGame()) {
          await _claim(account);
          state = _stateOf(_backend.account);
        } else {
          state = ChoosingInn(account, saved);
        }
    }
  }

  /// The game on this phone, as it would come back from the server.
  Future<SavedGame?> _phoneGame() async => switch (await _games.load()) {
    null => null,
    final game => _read(game.toPayloads()),
  };

  SavedGame? _read(Map<SaveTopic, Map<String, Object?>> payloads) {
    try {
      return SavedGame.fromPayloads(payloads);
    } on FormatException {
      // The screen says so, and nothing is lost: the backup stays.
      return null;
    }
  }

  /// Makes this phone the one whose inn the account keeps, after [first] is
  /// done.
  Future<BackendProblem?> _claim(
    Account account, {
    Future<BackendProblem?> Function()? first,
  }) async {
    final reply = await _backend.signOutOtherPhones();
    if (reply.problem case final problem?) return problem;
    if (await first?.call() case final problem?) return problem;
    await _sync.reset();
    await _store.write(_ownerKey, account.id);
    return null;
  }

  /// Sends a code to [email], to add it to this inn or to sign in with it.
  Future<BackendProblem?> requestCode(String email) => _inTurn(() async {
    switch (await _backend.requestCode(email)) {
      case Done(:final value):
        await _saveRequest(value);
        state = _stateOf(_backend.account);
        return null;
      case Failed(:final problem):
        return problem;
    }
  });

  /// Forgets the code, so that the user can type another email.
  Future<void> cancelRequest() => _inTurn(() async {
    await _saveRequest(null);
    state = _stateOf(_backend.account);
  });

  Future<BackendProblem?> confirmCode(String code) => _inTurn(() async {
    final request = _request;
    if (request == null) return BackendProblem.wrongCode;
    // Written first, in case the app is killed right after the server said yes.
    // Without an owner, the phone sends nothing before it has looked for an
    // inn that the account already has.
    await _store.write(_ownerKey, switch (request.purpose) {
      CodePurpose.keepGuest => _backend.account?.id ?? '',
      CodePurpose.signIn => '',
    });
    final reply = await _backend.confirmCode(request, code);
    if (reply.problem case final problem?) return problem;
    await _saveRequest(null);
    await _store.write(_signedOutKey, false);
    await _tend();
    return null;
  });

  /// Puts the inn from the account in place of the one on this phone.
  Future<BackendProblem?> bringBackInn() => _choose(
    first: () async {
      // Again, because the other phone may have saved more in the meantime.
      final saves = await _backend.loadSaves();
      if (saves case Done(:final value)) {
        final game = _read(value);
        if (game == null) return BackendProblem.refused;
        await _games.replaceWith(
          game,
          id: ref.read(newIdProvider)(),
          at: ref.read(clockProvider)(),
          zone: ref.read(timeZoneProvider),
        );
      }
      return saves.problem;
    },
  );

  /// Puts the inn on this phone in place of the one in the account.
  Future<BackendProblem?> keepThisInn() => _choose();

  Future<BackendProblem?> _choose({
    Future<BackendProblem?> Function()? first,
  }) => _inTurn(() async {
    final account = _backend.account;
    if (account == null) return BackendProblem.signedOut;
    final problem = await _claim(account, first: first);
    if (problem == null) await _tend();
    return problem;
  });

  /// The inn stays on the phone, and in the account as it is now.
  Future<void> signOut() => _inTurn(() async {
    final account = _backend.account;
    if (account != null && _owns(account)) await _send(account);
    await _store.write(_signedOutKey, true);
    await _backend.signOut();
    await _forgetAccount();
  });

  /// Deletes everything that the server has. The inn stays on the phone.
  Future<BackendProblem?> deleteAccount() => _inTurn(() async {
    // Written first and never taken back. If the answer gets lost, the phone
    // must not make a new guest for someone who wants to be gone.
    await _store.write(_signedOutKey, true);
    final reply = await _backend.deleteAccount();
    if (reply.problem case final problem?) return problem;
    await _forgetAccount();
    return null;
  });

  Future<void> _forgetAccount() async {
    await _sync.reset();
    await _saveRequest(null);
    await _store.write(_ownerKey, '');
    await _store.write(_userKey, const <String>[]);
    await _store.write(_lostKey, false);
    state = _stateOf(_backend.account);
  }
}
