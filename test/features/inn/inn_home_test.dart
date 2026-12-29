import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/local_time_zone.dart';
import 'package:night_inn/features/events/events.dart';
import 'package:night_inn/features/inn/inn.dart';
import 'package:night_inn/game/inn/day_phase.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';
import 'package:night_inn/game/inn/inn_view.dart';

import '../../game/inn/support.dart';
import '../../support/app_harness.dart';
import '../events/support.dart';

class _India extends LocalTimeZone {
  const new();

  @override
  Duration offsetAt(DateTime utc) => const Duration(hours: 5, minutes: 30);
}

void main() {
  late InnSprites sprites;
  setUpAll(() async => sprites = await loadSprites());
  tearDownAll(() => sprites.dispose());

  final route = GoRoute(
    path: '/',
    builder: (_, _) => const InnHome(loading: Text('loading')),
  );
  // 16:59 in India.
  var now = DateTime.utc(2026, 12, 28, 11, 29);
  setUp(() => now = DateTime.utc(2026, 12, 28, 11, 29));

  Future<ProviderContainer> start({
    Future<InnSprites> Function()? load,
    EventCalendar? calendar,
  }) => createTestContainer(
    now: () => now,
    routes: [route],
    overrides: [
      timeZoneProvider.overrideWithValue(const _India()),
      innSpritesProvider.overrideWith((_) => load == null ? sprites : load()),
      eventCalendarProvider.overrideWith((_) => calendar ?? EventCalendar([])),
    ],
  );

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 5; i++) {
      await tester.pump();
    }
  }

  InnView view(WidgetTester tester) => tester.widget(find.byType(InnView));

  testWidgets('shows the saved inn and follows its changes', (tester) async {
    final container = await start();
    await pumpApp(tester, container);
    await settle(tester);
    expect(
      find.bySemanticsLabel(
        'Night Inn by day. The innkeeper is waiting for guests.',
      ),
      findsOneWidget,
    );

    final guest = ({
      for (final name in sprites.guests.sprites.keys)
        name.substring(0, name.lastIndexOf('_')),
    }.toList()..sort()).first;
    await container
        .read(guestBookRepositoryProvider)
        .change((book) => book.welcome(guest, LocalDate(2026, 12, 28)));
    await container
        .read(innRepositoryProvider)
        .change((inn) => inn.hurt(AreaId.lobby, 10));
    await settle(tester);
    expect(view(tester).state.guestIds, [guest]);
    expect(
      find.bySemanticsLabel(
        'Night Inn by day. 1 guest is staying. '
        'The lobby is a little scuffed.',
      ),
      findsOneWidget,
    );
  });

  testWidgets('night falls while the app is open', (tester) async {
    await pumpApp(tester, await start());
    await settle(tester);
    expect(view(tester).phase, DayPhase.day);

    now = now.add(const Duration(hours: 1, minutes: 1));
    await tester.pump(const Duration(hours: 1, minutes: 1));
    expect(view(tester).phase, DayPhase.dusk);
    now = now.add(const Duration(hours: 3));
    await tester.pump(const Duration(hours: 3));
    expect(view(tester).phase, DayPhase.night);
  });

  testWidgets('knows the time when the app comes back', (tester) async {
    await pumpApp(tester, await start());
    await settle(tester);
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    now = now.add(const Duration(hours: 15));
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(view(tester).phase, DayPhase.dawn);
  });

  testWidgets('reports broken art and stays usable', (tester) async {
    await pumpApp(
      tester,
      await start(load: () async => throw const FormatException('bad sheet')),
    );
    await settle(tester);
    expect(tester.takeException(), isFormatException);
    expect(find.text('loading'), findsOneWidget);
  });

  testWidgets('a festival starts at midnight while the app is open', (
    tester,
  ) async {
    // 23:30 in India on 14 December.
    now = DateTime.utc(2026, 12, 14, 18);
    await pumpApp(tester, await start(calendar: testCalendar));
    await settle(tester);
    expect(view(tester).state.eventId, isNull);

    now = now.add(const Duration(minutes: 30));
    await tester.pump(const Duration(minutes: 30));
    await tester.pump();
    expect(view(tester).state.eventId, 'long_night_fair');
    expect(
      view(tester).semanticLabel,
      endsWith('It is dressed up for Long Night Fair.'),
    );
  });
}
