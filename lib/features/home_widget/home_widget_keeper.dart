import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:ni_widget/ni_widget.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/core/value.dart';
import 'package:night_inn/features/events/events.dart';
import 'package:night_inn/features/home_widget/home_widget_strings.dart';
import 'package:night_inn/features/home_widget/inn_picture.dart';
import 'package:night_inn/features/home_widget/widget_timeline.dart';
import 'package:night_inn/features/inn/inn.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/features/sleep/sleep.dart';
import 'package:night_inn/game/inn/day_phase.dart';
import 'package:night_inn/game/inn/inn_scene_state.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';

/// Draws one picture for the widget. Tests replace it, because drawing takes
/// real time.
final innPainterProvider =
    Provider<
      Future<InnWidgetPicture> Function(InnSprites, InnSceneState, DayPhase)
    >((_) => drawInnPicture);

/// How long the keeper waits before it draws, and between two pictures. Without
/// that, drawing would hold up the start of the app and whatever moves.
/// [Duration.zero] waits for nothing. Neither does a hidden app: nothing moves
/// then, and Android may end it at any moment.
typedef WidgetPace = ({Duration start, Duration picture});

final widgetPaceProvider = Provider<WidgetPace>(
  (_) => (
    // Also joins several changes, such as while the user decorates a room.
    start: const Duration(seconds: 2),
    // Enough for a few frames.
    picture: const Duration(milliseconds: 100),
  ),
);

/// Keeps the inn on the home screen up to date. Keep it running from the start
/// of the app.
///
/// It sends a week ahead whenever something changes or the app comes back, so
/// nothing has to run in between. The state is how the last try went, and null
/// before the first.
final homeWidgetKeeperProvider =
    NotifierProvider<HomeWidgetKeeper, WidgetUpdate?>(HomeWidgetKeeper.new);

class HomeWidgetKeeper extends Notifier<WidgetUpdate?> {
  Future<void> _last = Future.value();
  Future<void>? _waiting;

  /// What the widget has, to not send it again.
  _Sent? _sent;

  /// The pictures that the widget has. Most changes need none or few new ones.
  Map<_Look, InnWidgetPicture> _pictures = const {};

  bool _isHidden = false;

  /// Ends the wait that is under way.
  VoidCallback? _endRest;

  @override
  WidgetUpdate? build() {
    void follow(ProviderListenable<Object?> provider) =>
        // The app reports every provider that fails.
        ref.listen(provider, (_, _) => refresh(), onError: (_, _) {});
    follow(innProvider);
    follow(innDecorationsProvider);
    follow(innGuestBookProvider);
    follow(innSpritesProvider);
    follow(eventCalendarProvider);
    follow(sleepScheduleProvider);
    follow(openNightProvider);
    follow(lastSettledNightProvider);
    follow(lastArrivalsProvider);
    // The clock or the time zone may be another one by now.
    final lifecycle = AppLifecycleListener(
      onShow: () {
        _isHidden = false;
        unawaited(refresh());
      },
      onHide: () {
        _isHidden = true;
        _endRest?.call();
      },
    );
    ref
      ..onDispose(lifecycle.dispose)
      ..onDispose(() => _endRest?.call());
    return null;
  }

  /// Sends what has changed, if anything. Never throws: a failure is reported,
  /// and the next change or return to the app tries again.
  Future<void> refresh() => _waiting ??= _last = _last.then((_) async {
    if (ref.mounted) await _rest(ref.read(widgetPaceProvider).start);
    _waiting = null;
    if (!ref.mounted || state == WidgetUpdate.unsupported) return;
    try {
      await _send();
    } on Object catch (error, stack) {
      if (!ref.mounted) return;
      FlutterError.reportError(
        FlutterErrorDetails(
          exception: error,
          stack: stack,
          library: 'night_inn',
          context: ErrorDescription('while updating the home screen widget'),
        ),
      );
    }
  });

  Future<void> _rest(Duration time) async {
    if (_isHidden || time <= Duration.zero) return;
    final done = Completer<void>();
    // Android can hide the app just as the timer runs out. Then both end the
    // rest, before the line below that cancels the timer gets its turn.
    void end() {
      if (!done.isCompleted) done.complete();
    }

    final timer = Timer(time, end);
    _endRest = end;
    await done.future;
    timer.cancel();
    _endRest = null;
  }

  Future<void> _send() async {
    final inn = ref.read(innProvider).value;
    final decorations = ref.read(innDecorationsProvider).value;
    final book = ref.read(innGuestBookProvider).value;
    final sprites = ref.read(innSpritesProvider).value;
    final calendar = ref.read(eventCalendarProvider);
    final schedule = ref.read(sleepScheduleProvider);
    final openNight = ref.read(openNightProvider);
    final lastSettled = ref.read(lastSettledNightProvider);
    final arrivals = ref.read(lastArrivalsProvider);
    // Whatever is still loading calls again.
    if (inn == null ||
        decorations == null ||
        book == null ||
        sprites == null ||
        // The widget can do without the festivals if they fail.
        (calendar.isLoading && !calendar.hasValue) ||
        !schedule.hasValue ||
        !openNight.hasValue ||
        !lastSettled.hasValue ||
        // The picture can do without them if they fail.
        (arrivals.isLoading && !arrivals.hasValue)) {
      return;
    }

    final moments = planWidget(
      now: ref.read(clockProvider)(),
      zone: ref.read(timeZoneProvider),
      inn: inn,
      schedule: schedule.value,
      openNight: openNight.value,
      lastSettled: lastSettled.value,
      guestsOn: (date) => guestsInHouse(
        book: book,
        inn: inn,
        today: date,
        hasArt: sprites.knows,
        arrivals: arrivals.value ?? const [],
      ),
      eventOn: (date) => calendar.value?.on(date)?.id,
    );
    final looks = [
      for (final moment in moments)
        _Look(
          InnSceneState(
            inn: inn,
            decorations: decorations,
            guestIds: moment.guestIds,
            eventId: moment.eventId,
          ),
          moment.phase,
        ),
    ];
    final sent = _Sent(moments, looks);
    if (sent == _sent) return;

    final paint = ref.read(innPainterProvider);
    final widget = ref.read(innWidgetProvider);
    final pause = ref.read(widgetPaceProvider).picture;
    final pictures = <_Look, InnWidgetPicture>{};
    for (final look in looks) {
      if (pictures.containsKey(look)) continue;
      if (_pictures[look] case final known?) {
        pictures[look] = known;
        continue;
      }
      pictures[look] = await paint(sprites, look.scene, look.phase);
      await _rest(pause);
      if (!ref.mounted) return;
    }

    final names = {
      for (final (index, look) in pictures.keys.indexed) look: 'inn_$index',
    };
    final result = await widget.update(
      [
        for (final (index, moment) in moments.indexed)
          InnWidgetEntry(
            from: moment.from,
            content: InnWidgetContent(
              title: inn.name,
              message: moment.message,
              label: HomeWidgetStrings.label(
                moment.message,
                [
                  InnStrings.describe(
                    inn,
                    moment.phase,
                    moment.guestIds.length,
                  ),
                  if (moment.eventId case final id?)
                    EventsStrings.dressedUp(calendar.requireValue[id]!),
                ].join(' '),
              ),
              picture: names[looks[index]],
            ),
          ),
      ],
      pictures: {
        for (final MapEntry(key: look, value: picture) in pictures.entries)
          names[look]!: picture,
      },
    );
    _sent = sent;
    _pictures = pictures;
    if (ref.mounted) state = result;
  }
}

/// All that a picture depends on.
final class _Look extends Value {
  const new(this.scene, this.phase);

  final InnSceneState scene;
  final DayPhase phase;

  @override
  List<Object?> get props => [scene, phase];
}

final class _Sent extends Value {
  const new(this.moments, this.looks);

  final List<WidgetMoment> moments;
  final List<_Look> looks;

  @override
  List<Object?> get props => [moments, looks];
}
