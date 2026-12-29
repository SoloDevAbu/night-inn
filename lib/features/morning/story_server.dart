import 'package:night_inn/data/remote/backend.dart';
import 'package:night_inn/data/remote/supabase_requests.dart';
import 'package:night_inn/features/morning/sleep_stats.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Lets an AI write the story.
abstract interface class StoryServer {
  /// Null if there is no story by the AI, for whatever reason: the innkeeper
  /// then tells one from the book. Never throws.
  Future<String?> write(SleepStats stats);

  /// Shows [story] to the owner of the app, because the user found it
  /// offensive. False if that did not work. Never throws.
  Future<bool> report(String story);
}

/// The Edge Function `morning_story`. supabase/README.md describes it.
final class SupabaseStoryServer implements StoryServer {
  new(this._client, {Duration patience = usualPatience})
    : _requests = SupabaseRequests(_client, patience: patience);

  /// The server itself gives up on the AI after 15 seconds.
  static const usualPatience = Duration(seconds: 18);

  /// The server never sends a longer one.
  static const longestStory = 600;

  final SupabaseClient _client;
  final SupabaseRequests _requests;

  @override
  Future<String?> write(SleepStats stats) async {
    // Only users may ask, because every story costs money.
    if (_requests.account == null) return null;
    final reply = await _requests.ask(
      () => _client.functions.invoke('morning_story', body: stats.toJson()),
    );
    return switch (reply) {
      // One that the server had ready is no better than those on the phone,
      // which also know what was told lately.
      Done(
        value: FunctionResponse(
          data: {'story': final String story, 'source': 'ai'},
        ),
      )
          when story.trim().isNotEmpty && story.length <= longestStory =>
        story.trim(),
      _ => null,
    };
  }

  @override
  Future<bool> report(String story) async {
    if (_requests.account == null) return false;
    final reply = await _requests.ask(
      () => _client.rpc<bool>('report_story', params: {'story': story}),
    );
    // It says false to someone who has reported many today.
    return reply is Done<bool> && reply.value;
  }
}
