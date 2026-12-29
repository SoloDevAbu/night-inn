import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/remote/supabase_requests.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Asks the server for what the signed-in user shares with others.
abstract base class SupabaseReader {
  new(this.client, {Duration patience = SupabaseRequests.usualPatience})
    : _requests = SupabaseRequests(client, patience: patience);

  final SupabaseClient client;
  final SupabaseRequests _requests;

  /// [send] gets the id of the user.
  Future<Reply<T>> ask<T>(Future<T> Function(String me) send) async =>
      switch (_requests.account) {
        null => const Failed(BackendProblem.signedOut),
        final account => await _requests.askForData(() => send(account.id)),
      };

  /// Like [ask], and turns the answer into a [T] with [read].
  Future<Reply<T>> load<R, T>(
    Future<R> Function(String me) send,
    T Function(R answer) read,
  ) async {
    switch (await ask(send)) {
      case Failed(:final problem, :final code):
        return Failed(problem, code);
      case Done(:final value):
        try {
          return Done(read(value));
        } on FormatException {
          // Such as an inn from a newer version of the app.
          return const Failed(BackendProblem.refused);
        }
    }
  }
}
