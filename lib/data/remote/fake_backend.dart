import 'dart:async';

import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/remote/saved_game.dart';

/// A server in memory, for tests and for trying out the account screens with
/// `flutter run --dart-define=FAKE_BACKEND=true`. Every code is [code].
final class FakeBackend implements Backend {
  static const code = '123456';

  final _changes = StreamController<Account?>.broadcast();
  final _emails = <String, String>{};
  var _users = 0;

  /// Makes every request fail.
  BackendProblem? problem;

  /// Makes an answer to [problem] come from the server itself.
  String? problemCode;

  /// Makes writing to a table fail, by its topic, or `inn row` for the inn that
  /// friends see.
  final refusals = <String>{};

  /// What the server holds, by user.
  final Map<String, Map<SaveTopic, Map<String, Object?>>> saves = {};
  final Map<String, Map<String, Object?>> inns = {};

  /// The names of all requests that arrived.
  final log = <String>[];

  @override
  Account? account;

  @override
  Stream<Account?> get accounts => Stream<Account?>.multi((listener) {
    listener.add(account);
    final changes = _changes.stream.listen(listener.add);
    listener.onCancel = changes.cancel;
  }).distinct();

  void _enter(Account? next) {
    account = next;
    _changes.add(next);
  }

  /// What happens when another phone signs in to the same account.
  void endSession() => _enter(null);

  /// Adds an account that was made on another phone.
  String addAccount(
    String email, [
    Map<SaveTopic, Map<String, Object?>>? saved,
  ]) {
    final id = _newId();
    _emails[email] = id;
    if (saved != null) saves[id] = saved;
    return id;
  }

  String _newId() => 'user-${++_users}';

  Reply<T> _answer<T>(String name, T Function() work) {
    if (problem case final problem?) return Failed(problem, problemCode);
    log.add(name);
    return Done(work());
  }

  @override
  Future<Reply<void>> signInAsGuest() async =>
      _answer('guest', () => _enter(Account(id: _newId())));

  @override
  Future<Reply<CodeRequest>> requestCode(String email) async => _answer(
    'request',
    () => CodeRequest(
      (account?.isGuest ?? false) && !_emails.containsKey(email)
          ? CodePurpose.keepGuest
          : CodePurpose.signIn,
      email,
    ),
  );

  @override
  Future<Reply<void>> confirmCode(CodeRequest request, String code) async {
    if (problem == null && code != FakeBackend.code) {
      return const Failed(BackendProblem.wrongCode);
    }
    return _answer('confirm', () {
      final CodeRequest(:purpose, :email) = request;
      final id = switch (purpose) {
        CodePurpose.keepGuest => account!.id,
        CodePurpose.signIn => _emails[email] ?? _newId(),
      };
      _emails[email] = id;
      _enter(Account(id: id, email: email));
    });
  }

  @override
  Future<void> signOut() async {
    log.add('sign out');
    _enter(null);
  }

  @override
  Future<Reply<void>> signOutOtherPhones() async =>
      _answer('sign out others', () {});

  @override
  Future<Reply<void>> deleteAccount() async => _answer('delete', () {
    final id = account!.id;
    _emails.removeWhere((_, owner) => owner == id);
    saves.remove(id);
    inns.remove(id);
    _enter(null);
  });

  @override
  Future<Reply<Map<SaveTopic, Map<String, Object?>>>> loadSaves() async =>
      _answer('load', () => {...?saves[account?.id]});

  @override
  Future<Reply<void>> putSave(
    String userId,
    SaveTopic topic,
    Map<String, Object?> payload,
  ) => _put(topic.id, userId, () => (saves[userId] ??= {})[topic] = payload);

  @override
  Future<Reply<void>> putInn(String userId, Map<String, Object?> inn) =>
      _put('inn row', userId, () => inns[userId] = inn);

  Future<Reply<void>> _put(
    String name,
    String userId,
    void Function() save,
  ) async {
    // The rules of the tables only let users write their own rows.
    if (refusals.contains(name) || userId != account?.id) {
      return const Failed(BackendProblem.refused, '42501');
    }
    return _answer('put $name', save);
  }
}
