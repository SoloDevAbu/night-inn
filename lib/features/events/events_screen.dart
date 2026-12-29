import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/events/event_calendar.dart';
import 'package:night_inn/features/events/event_providers.dart';
import 'package:night_inn/features/events/events_routes.dart';
import 'package:night_inn/features/events/events_strings.dart';

/// The festival that is on, with what it brings, and those still to come.
class EventsScreen extends ConsumerWidget {
  const new({required this.parts, super.key});

  final List<FestivalPart> parts;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final calendar = ref.watch(eventCalendarProvider);
    final today = ref.watch(todayProvider);
    return PixelScreen(
      title: EventsStrings.title,
      child: ListView(
        padding: const EdgeInsets.all(PixelMetrics.gapSmall),
        children: switch (calendar) {
          AsyncValue(:final value?) => [
            if (value.on(today) case final festival?) ...[
              _Now(festival),
              for (final part in parts) ...[
                const SizedBox(height: PixelMetrics.gap),
                part(festival),
              ],
            ] else
              const PixelPanel(
                title: EventsStrings.quiet,
                child: PixelText(EventsStrings.quietStory),
              ),
            const SizedBox(height: PixelMetrics.gap),
            const PixelText(
              EventsStrings.howItWorks,
              color: NightPalette.textMuted,
            ),
            const SizedBox(height: PixelMetrics.gap),
            _Ahead(value.after(today)),
          ],
          AsyncError(isLoading: false) => [
            Semantics(
              container: true,
              liveRegion: true,
              child: const PixelText(EventsStrings.failed),
            ),
            const SizedBox(height: PixelMetrics.gap),
            PixelButton(
              label: EventsStrings.tryAgain,
              onPressed: () => ref.invalidate(eventCalendarProvider),
            ),
          ],
          _ => const [PixelText(EventsStrings.loading)],
        },
      ),
    );
  }
}

class _Now extends StatelessWidget {
  const new(this.festival);

  final Festival festival;

  @override
  Widget build(BuildContext context) => PixelPanel(
    title: festival.name,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        PixelText(
          EventsStrings.until(festival.event),
          style: PixelTextStyle.label,
          color: NightPalette.lamp,
        ),
        const SizedBox(height: PixelMetrics.gapSmall),
        PixelText(festival.story),
      ],
    ),
  );
}

class _Ahead extends StatelessWidget {
  const new(this.festivals);

  final List<({Festival festival, int days})> festivals;

  @override
  Widget build(BuildContext context) => PixelPanel(
    title: EventsStrings.ahead,
    child: Column(
      children: [
        for (final (index, (:festival, :days)) in festivals.indexed) ...[
          if (index > 0) const PixelDivider(),
          MergeSemantics(
            child: PixelListRow(
              title: festival.name,
              subtitle: EventsStrings.dates(festival.event),
              value: PixelText(
                EventsStrings.startsIn(days),
                color: NightPalette.textMuted,
              ),
            ),
          ),
        ],
      ],
    ),
  );
}
