import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/data/telemetry/analytics_event.dart';
import 'package:night_inn/data/telemetry/telemetry_providers.dart';
import 'package:night_inn/domain/inn/decoration.dart';
import 'package:night_inn/domain/quest/quest.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/features/economy/economy.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/quests/quest_book.dart';
import 'package:night_inn/features/quests/quest_master.dart';

final questBookProvider = FutureProvider<QuestBook>(
  (_) async => QuestBook.parse(
    await rootBundle.loadString('assets/content/quests/quests.json'),
  ),
  // The file is part of the app, so another try would fail as well.
  retry: (_, _) => null,
);

final questMasterProvider = Provider<QuestMaster>(
  (ref) => QuestMaster(
    quests: ref.watch(questRepositoryProvider),
    schedule: ref.watch(scheduleRepositoryProvider),
    streak: ref.watch(streakRepositoryProvider),
    nights: ref.watch(nightRepositoryProvider),
    inns: ref.watch(innRepositoryProvider),
    wallet: ref.watch(walletRepositoryProvider),
    guests: ref.watch(guestBookRepositoryProvider),
    decorations: ref.watch(decorationRepositoryProvider),
    settings: ref.watch(settingsStoreProvider),
    clock: ref.watch(clockProvider),
    zone: ref.watch(timeZoneProvider),
  ),
);

/// The quests of a day and of the week before it, oldest first.
final StreamProviderFamily<List<DailyQuest>, LocalDate> questsProvider =
    StreamProvider.autoDispose.family<List<DailyQuest>, LocalDate>((ref, date) {
      final quests = ref.watch(questRepositoryProvider);
      final db = ref.watch(databaseProvider);
      return db.watchTables([db.dailyQuests], () async {
        return [
          for (var days = QuestMaster.daysKept; days >= 0; days--)
            ...await quests.loadDay(date.addDays(-days)),
        ];
      });
    });

/// The day is null until the user has chosen a bedtime, and for a moment when
/// the app starts.
typedef QuestStatus = ({QuestDay? day, bool isReady, bool hasFailed});

/// Keeps the quests up to date. It runs from the start of the app, because the
/// user does most of them on other screens.
final questKeeperProvider = NotifierProvider<QuestKeeper, QuestStatus>(
  QuestKeeper.new,
);

class QuestKeeper extends Notifier<QuestStatus> {
  Future<void> _last = Future.value();
  Future<void>? _waiting;
  List<OwnedDecoration>? _decorations;
  String? _guest;

  @override
  QuestStatus build() {
    void onChange(Object? _) => unawaited(update());
    final changes = [
      // Everything that a quest asks for or depends on.
      ref.watch(scheduleRepositoryProvider).watch().listen(onChange),
      ref.watch(nightRepositoryProvider).watchOpen().listen(onChange),
      ref.watch(streakRepositoryProvider).watch().listen(onChange),
      ref.watch(innRepositoryProvider).watch().listen(onChange),
      ref.watch(walletRepositoryProvider).watch().listen(onChange),
      ref.watch(guestBookRepositoryProvider).watch().listen(onChange),
      ref.watch(decorationRepositoryProvider).watch().listen(_onDecorations),
    ];
    for (final change in changes) {
      change.onError(_report);
      ref.onDispose(change.cancel);
    }
    ref.listen(settledNightsProvider, (_, _) => onChange(null));

    // The guest book does not tell who was looked at, but the address does.
    final screens = ref.watch(routerProvider).routerDelegate;
    void onScreen() {
      final segments = screens.currentConfiguration.isEmpty
          ? const <String>[]
          : screens.state.uri.pathSegments;
      final guest = switch (segments) {
        ['guests', final id] => id,
        _ => null,
      };
      if (guest == _guest) return;
      _guest = guest;
      if (guest == null) return;
      unawaited(_run((master) => master.noteGuestPage(guest)));
      unawaited(update());
    }

    screens.addListener(onScreen);
    final lifecycle = AppLifecycleListener(onShow: update);
    ref
      ..onDispose(() => screens.removeListener(onScreen))
      ..onDispose(lifecycle.dispose);
    return (day: null, isReady: false, hasFailed: false);
  }

  void _onDecorations(List<OwnedDecoration> now) {
    final before = _decorations;
    _decorations = now;
    if (before != null) {
      unawaited(_run((master) => master.noteDecorations(before, now)));
    }
    unawaited(update());
  }

  /// Looks at everything again. Calling it again does no harm. Never throws: a
  /// failure is reported and shows in the state.
  Future<void> update() => _waiting ??= _run((master) async {
    _waiting = null;
    try {
      final book = await ref.read(questBookProvider.future);
      if (!ref.mounted) return;
      final decorations = await ref.read(decorationCatalogProvider.future);
      final prices = [
        for (final item in decorations.items)
          if (item.decoration.packId == null) item.price,
      ]..sort();
      final day = await master.update(book, cheapestDecoration: prices.first);
      if (ref.mounted) state = (day: day, isReady: true, hasFailed: false);
    } on Object catch (error, stack) {
      if (!ref.mounted) return;
      // Many changes in a row would report the same failure again and again.
      if (!state.hasFailed) _report(error, stack);
      state = (day: state.day, isReady: true, hasFailed: true);
    }
  });

  /// Like [update], after the user has asked for another try.
  Future<void> retry() {
    // Or it would only get the same error again.
    if (ref.read(questBookProvider).hasError) ref.invalidate(questBookProvider);
    if (ref.read(decorationCatalogProvider).hasError) {
      ref.invalidate(decorationCatalogProvider);
    }
    return update();
  }

  /// Pays the reward of a finished quest. Returns whether it was paid just now.
  Future<bool> collect(DailyQuest quest) async {
    final telemetry = ref.read(telemetryProvider);
    final isPaid = await ref.read(questMasterProvider).collect(quest);
    if (isPaid) telemetry.track(const AnalyticsEvent.questFinished());
    return isPaid;
  }

  /// One at a time, because each step reads what the one before has saved.
  Future<void> _run(Future<void> Function(QuestMaster master) work) =>
      _last = _last.then((_) async {
        if (!ref.mounted) return;
        try {
          await work(ref.read(questMasterProvider));
        } on Object catch (error, stack) {
          _report(error, stack);
        }
      });

  void _report(Object error, StackTrace stack) {
    // The app is shutting down, so nothing works any more.
    if (!ref.mounted) return;
    FlutterError.reportError(
      FlutterErrorDetails(
        exception: error,
        stack: stack,
        library: 'night_inn',
        context: ErrorDescription('while looking after the quests'),
      ),
    );
  }
}
