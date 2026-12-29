import 'dart:async';

import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/remote/saved_game.dart';
import 'package:night_inn/data/remote/supabase_requests.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The real server. supabase/README.md describes its tables.
final class SupabaseBackend implements Backend {
  new(this._client, {Duration patience = SupabaseRequests.usualPatience})
    : _requests = SupabaseRequests(_client, patience: patience);

  final SupabaseClient _client;
  final SupabaseRequests _requests;

  GoTrueClient get _auth => _client.auth;

  Future<Reply<T>> _ask<T>(Future<T> Function() send) => _requests.ask(send);

  @override
  Account? get account => _requests.account;

  @override
  Stream<Account?> get accounts => Stream<Account?>.multi((listener) {
    listener.add(account);
    final changes = _auth.onAuthStateChange.listen(
      (_) => listener.add(account),
      // Such as a failed refresh. Whatever needs the server will notice.
      onError: (_) {},
    );
    listener.onCancel = changes.cancel;
  }).distinct();

  @override
  Future<Reply<void>> signInAsGuest() => _ask(_auth.signInAnonymously);

  @override
  Future<Reply<CodeRequest>> requestCode(String email) async {
    if (account?.isGuest ?? false) {
      final reply = await _ask(
        () => _auth.updateUser(UserAttributes(email: email)),
      );
      switch (reply) {
        case Done():
          return Done(CodeRequest(CodePurpose.keepGuest, email));
        case Failed(code: 'email_exists'):
        case Failed(problem: BackendProblem.signedOut):
          break;
        case Failed(:final problem, :final code):
          return Failed(problem, code);
      }
    }
    final reply = await _ask(() => _auth.signInWithOtp(email: email));
    return switch (reply) {
      Done() => Done(CodeRequest(CodePurpose.signIn, email)),
      Failed(:final problem, :final code) => Failed(problem, code),
    };
  }

  @override
  Future<Reply<void>> confirmCode(CodeRequest request, String code) async {
    final before = _auth.currentSession;
    final reply = await _ask(
      () => _auth.verifyOTP(
        email: request.email,
        token: code,
        type: switch (request.purpose) {
          CodePurpose.keepGuest => OtpType.emailChange,
          CodePurpose.signIn => OtpType.email,
        },
      ),
    );
    if (reply is Done &&
        before != null &&
        before.user.isAnonymous &&
        before.user.id != account?.id) {
      // Nobody can sign in as this guest any more, so nobody could delete it
      // later. If this fails, only the look of an inn without an owner stays.
      await _ask(
        () => _client
            .rpc<void>('delete_account')
            .setHeader('Authorization', 'Bearer ${before.accessToken}'),
      );
    }
    return reply;
  }

  @override
  Future<void> signOut() async {
    // The client forgets the session first, whatever the server answers.
    await _ask(_auth.signOut);
  }

  @override
  Future<Reply<void>> signOutOtherPhones() async {
    // The client hides it when this phone's own session has ended.
    final alive = await _ask(_auth.refreshSession);
    if (alive is Failed<AuthResponse>) return alive;
    return await _ask(() => _auth.signOut(scope: SignOutScope.others));
  }

  @override
  Future<Reply<void>> deleteAccount() async {
    // Members of the same group who delete their accounts at the same moment
    // can block each other. Nothing is deleted then.
    const deadlock = '40P01';
    Reply<void> reply;
    var tries = 0;
    do {
      reply = await _ask(() => _client.rpc<void>('delete_account'));
    } while (reply is Failed<void> && reply.code == deadlock && ++tries < 3);
    if (reply is Done) await signOut();
    return reply;
  }

  @override
  Future<Reply<Map<SaveTopic, Map<String, Object?>>>> loadSaves() =>
      _ask(() async {
        final rows = await _client.from('saves').select('topic, payload');
        return {
          for (final row in rows)
            for (final topic in SaveTopic.values)
              if (topic.id == row['topic'])
                topic: row['payload'] as Map<String, Object?>,
        };
      });

  @override
  Future<Reply<void>> putSave(
    String userId,
    SaveTopic topic,
    Map<String, Object?> payload,
  ) =>
      _put('saves', {'user_id': userId, 'topic': topic.id, 'payload': payload});

  @override
  Future<Reply<void>> putInn(String userId, Map<String, Object?> inn) =>
      _put('inns', {'owner_id': userId, ...inn});

  Future<Reply<void>> _put(String table, Map<String, Object?> row) =>
      _requests.askForData(() => _client.from(table).upsert(row));
}
