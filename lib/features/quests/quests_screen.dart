import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/domain/quest/quest.dart';
import 'package:night_inn/domain/quest/quest_rules.dart';
import 'package:night_inn/features/quests/quest_card.dart';
import 'package:night_inn/features/quests/quest_master.dart';
import 'package:night_inn/features/quests/quest_providers.dart';
import 'package:night_inn/features/quests/quests_strings.dart';
import 'package:night_inn/features/sleep/sleep.dart';

/// The quests of today and for tonight, and rewards that are still waiting.
class QuestsScreen extends ConsumerStatefulWidget {
  const new({super.key});

  @override
  ConsumerState<QuestsScreen> createState() => _QuestsScreenState();
}

class _QuestsScreenState extends ConsumerState<QuestsScreen> {
  Timer? _change;

  @override
  void initState() {
    super.initState();
    unawaited(ref.read(questKeeperProvider.notifier).update());
    ref.listenManual(
      questKeeperProvider,
      (_, status) => _wait(status.day),
      fireImmediately: true,
    );
  }

  /// Bedtime or the morning can come while the screen is open.
  void _wait(QuestDay? day) {
    _change?.cancel();
    if (day == null) return;
    final left = day.changesAt.difference(ref.read(clockProvider)());
    // Already past while the user oversleeps with the inn open. Closing it
    // brings the next change.
    if (left <= Duration.zero) return;
    _change = Timer(left, ref.read(questKeeperProvider.notifier).update);
  }

  @override
  void dispose() {
    _change?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final status = ref.watch(questKeeperProvider);
    final day = status.day;
    final quests = day == null
        ? null
        : ref.watch(questsProvider(day.date)).value;
    return PixelScreen(
      title: QuestsStrings.title,
      child: ListView(
        padding: const EdgeInsets.all(PixelMetrics.gapSmall),
        children: [
          if (status.hasFailed) ...[
            const _Failed(),
            const SizedBox(height: PixelMetrics.gap),
          ],
          if (day != null && quests != null)
            _List(day: day, quests: quests)
          else if (!status.hasFailed)
            if (status.isReady && day == null)
              const _NoBedtime()
            else
              const PixelText(QuestsStrings.loading),
        ],
      ),
    );
  }
}

class _Failed extends ConsumerWidget {
  const new();

  @override
  Widget build(BuildContext context, WidgetRef ref) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        container: true,
        liveRegion: true,
        child: const PixelText(QuestsStrings.failed),
      ),
      const SizedBox(height: PixelMetrics.gapSmall),
      PixelButton(
        label: QuestsStrings.tryAgain,
        onPressed: ref.read(questKeeperProvider.notifier).retry,
      ),
    ],
  );
}

class _NoBedtime extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => PixelPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const PixelText(QuestsStrings.noBedtime),
        const SizedBox(height: PixelMetrics.gap),
        PixelButton(
          label: QuestsStrings.chooseBedtime,
          onPressed: () => unawaited(context.push(bedtimesLocation)),
        ),
      ],
    ),
  );
}

class _List extends StatelessWidget {
  const new({required this.day, required this.quests});

  final QuestDay day;
  final List<DailyQuest> quests;

  @override
  Widget build(BuildContext context) {
    final QuestDay(:date, :isDaytime, :night) = day;
    final waiting = [
      for (final quest in quests)
        if (quest.date != date && quest.isComplete && !quest.isClaimed) quest,
    ];
    final today = [
      for (final quest in quests)
        if (quest.date == date && !QuestRules.isForNight(quest.kind)) quest,
    ];
    final tonight = [
      for (final quest in quests)
        if (quest.date == date && QuestRules.isForNight(quest.kind)) quest,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (isDaytime) ...[
          if (waiting.isNotEmpty) ...[
            const _Heading(QuestsStrings.waiting),
            for (final quest in waiting) _card(quest),
          ],
          const _Heading(QuestsStrings.today),
          Semantics(
            container: true,
            child: PixelText(
              today.isEmpty
                  ? QuestsStrings.newInn
                  : today.every((quest) => quest.isClaimed)
                  ? QuestsStrings.allDone
                  : QuestsStrings.until(
                      formatTime(context, night.localBedtime),
                    ),
              color: NightPalette.textMuted,
            ),
          ),
          const SizedBox(height: PixelMetrics.gapSmall),
          for (final quest in today) _card(quest),
        ] else ...[
          Semantics(
            container: true,
            child: const PixelPanel(child: PixelText(QuestsStrings.resting)),
          ),
          const SizedBox(height: PixelMetrics.gap),
        ],
        if (tonight.isNotEmpty) ...[
          const _Heading(QuestsStrings.tonight),
          for (final quest in tonight) _card(quest),
        ],
        Semantics(
          container: true,
          child: const PixelText(
            QuestsStrings.keeps,
            color: NightPalette.textMuted,
          ),
        ),
      ],
    );
  }

  Widget _card(DailyQuest quest) => Padding(
    key: ValueKey(quest.id),
    padding: const EdgeInsets.only(bottom: PixelMetrics.gap),
    child: QuestCard(
      quest,
      isDaytime: day.isDaytime,
      night: quest.date == day.date ? day.night : null,
    ),
  );
}

class _Heading extends StatelessWidget {
  const new(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: PixelMetrics.gapSmall),
    child: Semantics(
      container: true,
      header: true,
      child: PixelText(text, style: PixelTextStyle.title),
    ),
  );
}
