import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/remote/remote_providers.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/features/morning/sleep_stats.dart';
import 'package:night_inn/features/morning/story_book.dart';
import 'package:night_inn/features/morning/story_server.dart';

/// What the innkeeper tells about a night.
final class MorningStory extends Value {
  const new(this.text, {required this.isByAi});

  final String text;
  final bool isByAi;

  @override
  List<Object?> get props => [text, isByAi];
}

/// Whether the sleep stats of a night may be sent away for a story by an AI.
/// Off until the user agrees. Change it with [allowAiStories].
final NotifierProvider<SettingNotifier<bool>, bool> aiStoriesProvider =
    settingProvider('morning.ai_stories', false);

/// Whether the user has said yes or no to that.
final NotifierProvider<SettingNotifier<bool>, bool> aiStoriesAnsweredProvider =
    settingProvider('morning.ai_stories_answered', false);

/// Saves what the user wants, so that they are not asked again.
Future<void> allowAiStories(WidgetRef ref, {required bool allowed}) async {
  final answered = ref.read(aiStoriesAnsweredProvider.notifier);
  await ref.read(aiStoriesProvider.notifier).set(allowed);
  await answered.set(true);
}

/// The stories of the last nights, oldest first, each as JSON. Only on this
/// phone.
final NotifierProvider<SettingNotifier<List<String>>, List<String>>
_toldProvider = settingProvider('morning.told_stories', const []);

final storyBookProvider = FutureProvider<StoryBook>(
  (_) async => StoryBook.parse(
    await rootBundle.loadString('assets/content/stories/stories.json'),
  ),
  retry: _never,
);

/// Null in a build without a server.
final storyServerProvider = FutureProvider<StoryServer?>((ref) async {
  final client = await ref.watch(supabaseClientProvider.future);
  return client == null ? null : SupabaseStoryServer(client);
}, retry: _never);

/// The story of a settled night, by the night's id. Once told it stays the
/// same.
///
/// Keeps going when the user leaves the screen, because asking twice would
/// cost twice.
final FutureProviderFamily<MorningStory, String> morningStoryProvider =
    FutureProvider.family<MorningStory, String>((ref, nightId) async {
      for (final entry in ref.read(_toldProvider)) {
        final (id, story) = _decode(entry);
        if (id == nightId) return story;
      }

      final record = await ref.read(nightRepositoryProvider).load(nightId);
      if (record == null) throw StateError('No such night');
      final streak = await ref.read(streakRepositoryProvider).load();
      final isLatest = streak.lastNight == record.night.plan;
      final stats = SleepStats.of(
        record,
        streak: isLatest ? streak.current : 0,
      );
      final isNews =
          isLatest && _isRecent(record.night, ref.read(clockProvider)());

      final written = isNews && ref.read(aiStoriesProvider)
          ? await _askServer(ref, stats)
          : null;
      if (written != null) {
        final story = MorningStory(written, isByAi: true);
        await _keep(ref, nightId, story);
        return story;
      }

      final book = await ref.read(storyBookProvider.future);
      final story = MorningStory(
        book.tell(
          stats,
          seed: record.night.plan.bedtime.millisecondsSinceEpoch,
          told: isNews
              ? {
                  for (final entry in ref.read(_toldProvider))
                    _decode(entry).$2.text,
                }
              : const {},
        ),
        isByAi: false,
      );
      // An old night gets the same story each time anyway, and must not push
      // out the story of a newer one.
      if (isNews) await _keep(ref, nightId, story);
      return story;
    }, retry: _never);

/// The files are part of the app, so another try would fail as well.
Duration? _never(int count, Object error) => null;

const _keptStories = 14;

bool _isRecent(Night night, DateTime now) =>
    now.difference(night.closedAt!).abs() < const Duration(hours: 24);

Future<String?> _askServer(Ref ref, SleepStats stats) async {
  try {
    final server = await ref
        .read(storyServerProvider.future)
        // Opening the connection can hang, and nobody should wait for that.
        .timeout(const Duration(seconds: 5), onTimeout: () => null);
    // The user may have switched it off in the meantime.
    if (!ref.read(aiStoriesProvider)) return null;
    return await server?.write(stats);
  } on Object catch (error, stack) {
    // The story can come from the book just as well.
    _report(error, stack, 'while asking for a story');
    return null;
  }
}

Future<void> _keep(Ref ref, String nightId, MorningStory story) async {
  final told = ref.read(_toldProvider);
  final entry = jsonEncode({
    'night': nightId,
    'text': story.text,
    'ai': story.isByAi,
  });
  try {
    await ref.read(_toldProvider.notifier).set([
      ...told.skip(
        told.length < _keptStories ? 0 : told.length + 1 - _keptStories,
      ),
      entry,
    ]);
  } on Object catch (error, stack) {
    // The user can read it now, and gets another one next time.
    _report(error, stack, 'while keeping a story');
  }
}

(String, MorningStory) _decode(String entry) {
  final json = jsonDecode(entry) as Map<String, Object?>;
  return (
    json['night']! as String,
    MorningStory(json['text']! as String, isByAi: json['ai']! as bool),
  );
}

void _report(Object error, StackTrace stack, String context) =>
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'night_inn',
        context: ErrorDescription(context),
      ),
    );
