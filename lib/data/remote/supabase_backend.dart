import 'dart:async';

import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/remote/saved_game.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// The real server. supabase/README.md describes its tables.
final class SupabaseBackend implements Backend {
  new(this._client, {this._patience = const Duration(seconds: 20)});

  final SupabaseClient _client;
  final Duration _patience;

  GoTrueClient get _auth => _client.auth;

  @override
  Account? get account => _accountOf(_auth.currentSession);

  static Account? _accountOf(Session? session) {
    final user = session?.user;
    if (user == null) return null;
    return Account(id: user.id, email: user.isAnonymous ? null : user.email);
  }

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

  /// The access rules said no.
  static const _denied = '42501';

  Future<Reply<void>> _put(String table, Map<String, Object?> row) async {
    final reply = await _ask(() => _client.from(table).upsert(row));
    if (reply
        case Failed(
          :final code,
          problem: BackendProblem.signedOut || BackendProblem.refused,
        )
        when reply.problem == BackendProblem.signedOut || code == _denied) {
      // Another phone may have taken over or deleted the account, while the
      // pass that this one holds is still valid for a while. Asking for a new
      // one settles it: the client signs out if the session has ended.
      await _ask(_auth.refreshSession);
      if (account == null) return Failed(BackendProblem.signedOut, code);
    }
    return reply;
  }

  Future<Reply<T>> _ask<T>(Future<T> Function() send) async {
    try {
      return Done(await send().timeout(_patience));
    } on AuthRetryableFetchException catch (error) {
      return Failed(BackendProblem.unreachable, error.statusCode);
    } on AuthException catch (error) {
      return Failed(_authProblem(error), error.code);
    } on PostgrestException catch (error) {
      return Failed(_dataProblem(error.code ?? ''), error.code);
    } on Exception {
      // No connection, no answer in time, or an answer from something else,
      // such as the sign-in page of a hotel.
      return const Failed(BackendProblem.unreachable);
    }
  }

  static BackendProblem _authProblem(AuthException error) =>
      switch (error.code) {
        'otp_expired' => BackendProblem.wrongCode,
        'email_address_invalid' ||
        'validation_failed' => BackendProblem.badEmail,
        'user_not_found' ||
        'session_not_found' ||
        'session_expired' ||
        'refresh_token_not_found' ||
        'refresh_token_already_used' ||
        'bad_jwt' => BackendProblem.signedOut,
        _ when error is AuthSessionMissingException => BackendProblem.signedOut,
        _ when error.statusCode == '429' => BackendProblem.tooMany,
        _ => BackendProblem.refused,
      };

  /// [code] is from Postgres, from PostgREST or, without either, from HTTP.
  static BackendProblem _dataProblem(String code) => switch (code) {
    '429' => BackendProblem.tooMany,
    // The row has no owner, so the account is gone.
    '23503' ||
    '401' ||
    'PGRST301' ||
    'PGRST302' ||
    'PGRST303' => BackendProblem.signedOut,
    _ when _isTrouble.hasMatch(code) => BackendProblem.unreachable,
    _ => BackendProblem.refused,
  };

  /// Trouble on the server that passes: no database connection, a deadlock,
  /// too little memory, a shutdown, or any HTTP error from 500.
  static final _isTrouble = RegExp(
    r'^(PGRST00\d|(08|40|53|57)[0-9A-Z]{3}|5\d\d|408)$',
  );
}
