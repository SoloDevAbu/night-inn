import 'dart:async';

import 'package:night_inn/data/remote/backend.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Sends requests to Supabase and turns whatever goes wrong into a
/// [BackendProblem].
final class SupabaseRequests {
  const new(this._client, {this.patience = usualPatience});

  static const usualPatience = Duration(seconds: 20);

  final SupabaseClient _client;

  /// How long an answer may take.
  final Duration patience;

  /// Null while signed out.
  Account? get account => switch (_client.auth.currentSession?.user) {
    null => null,
    final user => Account(
      id: user.id,
      email: user.isAnonymous ? null : user.email,
    ),
  };

  /// The access rules said no.
  static const _denied = '42501';

  /// Like [ask], for tables and functions that need a user who is signed in.
  Future<Reply<T>> askForData<T>(Future<T> Function() send) async {
    final reply = await ask(send);
    if (reply
        case Failed(
          :final code,
          problem: BackendProblem.signedOut || BackendProblem.refused,
        )
        when reply.problem == BackendProblem.signedOut || code == _denied) {
      // Another phone may have taken over or deleted the account, while the
      // pass that this one holds is still valid for a while. Asking for a new
      // one settles it: the client signs out if the session has ended.
      await ask(_client.auth.refreshSession);
      if (account == null) return Failed(BackendProblem.signedOut, code);
    }
    return reply;
  }

  Future<Reply<T>> ask<T>(Future<T> Function() send) async {
    try {
      return Done(await send().timeout(patience));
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
