import 'dart:async';

import 'package:flame/components.dart' show Component;
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/time/wall_time.dart';
import 'package:night_inn/features/events/events.dart';
import 'package:night_inn/features/inn/guests_in_house.dart';
import 'package:night_inn/features/inn/inn_providers.dart';
import 'package:night_inn/features/inn/inn_strings.dart';
import 'package:night_inn/game/inn/day_phase.dart';
import 'package:night_inn/game/inn/inn_scene_state.dart';
import 'package:night_inn/game/inn/inn_view.dart';

/// The user's own inn, live.
class InnHome extends ConsumerStatefulWidget {
  const new({required this.loading, this.layers, this.onRoomTap, super.key});

  /// Shown until the inn is loaded, and if it cannot be. The app reports
  /// every provider that fails.
  final Widget loading;

  /// See [InnView.layers].
  final List<Component> Function()? layers;

  /// See [InnView.onRoomTap].
  final InnRoomTap? onRoomTap;

  @override
  ConsumerState<InnHome> createState() => _InnHomeState();
}

class _InnHomeState extends ConsumerState<InnHome> {
  late final AppLifecycleListener _lifecycle;
  Timer? _nextPhase;
  late DayPhase _phase;

  @override
  void initState() {
    super.initState();
    _readClock();
    _lifecycle = AppLifecycleListener(
      // The user may have been away for hours, or in another time zone.
      onShow: () => setState(_readClock),
      onHide: () => _nextPhase?.cancel(),
    );
  }

  void _readClock() {
    final now = ref.read(clockProvider)();
    final zone = ref.read(timeZoneProvider);
    final local = now.add(zone.offsetAt(now));
    final time = WallTime(local.hour, local.minute);
    _phase = DayPhase.at(time);
    _nextPhase?.cancel();
    _nextPhase = Timer(_phase.remainingAt(time), () => setState(_readClock));
  }

  @override
  void dispose() {
    _nextPhase?.cancel();
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final inn = ref.watch(innProvider).value;
    final decorations = ref.watch(innDecorationsProvider).value;
    final book = ref.watch(innGuestBookProvider).value;
    final art = ref.watch(innSpritesProvider).value;
    if (art == null || inn == null || decorations == null || book == null) {
      return widget.loading;
    }

    final guests = guestsInHouse(
      book: book,
      inn: inn,
      today: ref.watch(todayProvider),
      hasArt: art.knows,
      arrivals: ref.watch(lastArrivalsProvider).value ?? const [],
    );
    // Without it the inn just looks as it always does.
    final festival = ref.watch(currentFestivalProvider).value;
    return InnView(
      sprites: art,
      state: InnSceneState(
        inn: inn,
        decorations: decorations,
        guestIds: guests,
        eventId: festival?.id,
      ),
      phase: _phase,
      layers: widget.layers,
      onRoomTap: widget.onRoomTap,
      semanticLabel: [
        InnStrings.describe(inn, _phase, guests.length),
        if (festival != null) EventsStrings.dressedUp(festival),
      ].join(' '),
    );
  }
}
