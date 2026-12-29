import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:ni_widget/ni_widget.dart';
import 'package:ni_widget/ni_widget_fake.dart';
import 'package:night_inn/app/first_inn.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/domain/inn/inn.dart';
import 'package:night_inn/domain/night/night.dart';
import 'package:night_inn/domain/time/local_date.dart';
import 'package:night_inn/domain/time/local_time_zone.dart';
import 'package:night_inn/domain/time/sleep_schedule.dart';
import 'package:night_inn/domain/time/wall_time.dart';
import 'package:night_inn/features/events/events.dart';
import 'package:night_inn/features/home_widget/home_widget_keeper.dart';
import 'package:night_inn/features/home_widget/home_widget_strings.dart';
import 'package:night_inn/features/inn/inn.dart';
import 'package:night_inn/features/native/native.dart';
import 'package:night_inn/game/inn/day_phase.dart';
import 'package:night_inn/game/inn/inn_sprites.dart';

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

  // 16:00 in India.
  final afternoon = DateTime.utc(2026, 12, 28, 10, 30);
  late DateTime now;
  late FakeInnWidget phone;
  late List<DayPhase> painted;
  late Set<String?> events;
  StateError? failure;

  setUp(() {
    now = afternoon;
    painted = [];
    events = {};
    failure = null;
  });

  Future<ProviderContainer> start(
    WidgetTester tester, {
    bool isPlaced = true,
    bool isSupported = true,
    EventCalendar Function()? calendar,
    WidgetPace pace = (start: Duration.zero, picture: Duration.zero),
  }) async {
    final container = await createTestContainer(
      now: () => now,
      widgetPace: pace,
      routes: [GoRoute(path: '/', builder: (_, _) => const SizedBox())],
      startup: [firstInnProvider],
      overrides: [
        timeZoneProvider.overrideWithValue(const _India()),
        innSpritesProvider.overrideWith((_) => sprites),
        eventCalendarProvider.overrideWith(
          (_) => calendar == null ? EventCalendar([]) : calendar(),
        ),
        innPainterProvider.overrideWithValue((_, scene, phase) async {
          if (failure case final failure?) throw failure;
          painted.add(phase);
          events.add(scene.eventId);
          return InnWidgetPicture(
            png: Uint8List.fromList([phase.index, scene.inn.areas.length]),
            focusLeft: 0,
            focusTop: 0,
            focusWidth: 1,
            focusHeight: 1,
          );
        }),
      ],
    );
    phone = container.read(innWidgetProvider) as FakeInnWidget
      ..isPlaced = isPlaced
      ..isSupported = isSupported;
    container.listen(homeWidgetKeeperProvider, (_, _) {});
    await pumpApp(tester, container);
    return container;
  }

  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 40; i++) {
      await tester.pump();
    }
  }

  void leaveAndReturn(WidgetTester tester, Duration away) {
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    now = now.add(away);
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
  }

  testWidgets('sends the inn, now and later', (tester) async {
    final container = await start(tester);
    await settle(tester);
    expect(container.read(homeWidgetKeeperProvider), WidgetUpdate.updated);
    final content = phone.content!;
    expect(content.title, 'Night Inn');
    expect(content.message, HomeWidgetStrings.guests(0));
    expect(
      content.label,
      'Waiting for guests. '
      'Night Inn by day. The innkeeper is waiting for guests.',
    );
    expect(phone.picture!.png.first, DayPhase.day.index);

    now = now.add(const Duration(hours: 6));
    expect(phone.picture!.png.first, DayPhase.night.index);
    // Nobody came, so tomorrow looks like today.
    expect(painted.toSet(), DayPhase.values.toSet());
    expect(painted, hasLength(DayPhase.values.length));
  });

  testWidgets('follows the inn, the guests and the night', (tester) async {
    final container = await start(tester);
    await settle(tester);

    await container
        .read(innRepositoryProvider)
        .change((inn) => inn.hurt(AreaId.lobby, 40));
    await settle(tester);
    expect(phone.content!.message, HomeWidgetStrings.damaged(AreaId.lobby));

    await container
        .read(innRepositoryProvider)
        .change((inn) => inn.mend(AreaId.lobby, 40));
    final guest = ({
      for (final name in sprites.guests.sprites.keys)
        name.substring(0, name.lastIndexOf('_')),
    }.toList()..sort()).first;
    await container
        .read(guestBookRepositoryProvider)
        .change((book) => book.welcome(guest, LocalDate(2026, 12, 28)));
    await settle(tester);
    expect(phone.content!.message, HomeWidgetStrings.guests(1));

    final schedule = SleepSchedule.everyDay(
      SleepPlan(bedtime: WallTime(23, 0), wakeTime: WallTime(7, 0)),
    );
    final plan = schedule.nightOf(LocalDate(2026, 12, 28), const _India());
    now = plan.bedtime;
    await container
        .read(nightRepositoryProvider)
        .open(Night.open(id: 'n', plan: plan, at: now));
    await settle(tester);
    expect(phone.content!.message, HomeWidgetStrings.asleep);
    now = plan.wakeTime;
    expect(phone.content!.message, HomeWidgetStrings.morning);
  });

  testWidgets('sends nothing twice and draws only what is new', (tester) async {
    final container = await start(tester);
    await settle(tester);
    final sent = phone.updates;
    painted.clear();

    leaveAndReturn(tester, const Duration(minutes: 5));
    await settle(tester);
    expect(phone.updates, sent);

    await container
        .read(innRepositoryProvider)
        .change((inn) => inn.rename('The Sleepy Bat'));
    await settle(tester);
    expect(phone.content!.title, 'The Sleepy Bat');
    expect(phone.updates, sent + 1);

    painted.clear();
    // By now the plan reaches a day further.
    leaveAndReturn(tester, const Duration(days: 1));
    await settle(tester);
    expect(phone.updates, sent + 2);
    expect(painted, isEmpty);
  });

  testWidgets('waits for the app to start and draws one by one', (
    tester,
  ) async {
    const quiet = Duration(seconds: 2);
    const picture = Duration(milliseconds: 100);
    final container = await start(
      tester,
      pace: (start: quiet, picture: picture),
    );
    await settle(tester);
    // Joins with the first one, which has not begun.
    await container
        .read(innRepositoryProvider)
        .change((inn) => inn.rename('The Sleepy Bat'));
    await settle(tester);
    expect(painted, isEmpty);

    await tester.pump(quiet);
    await settle(tester);
    expect(painted, hasLength(1));
    expect(phone.updates, 0);
    for (var i = 2; i <= DayPhase.values.length; i++) {
      await tester.pump(picture);
      await settle(tester);
      expect(painted, hasLength(i));
    }
    await tester.pump(picture);
    await settle(tester);
    expect(phone.updates, 1);
    expect(phone.content!.title, 'The Sleepy Bat');
    await tester.pump(quiet);
  });

  testWidgets('waits no longer once the app is hidden', (tester) async {
    const long = Duration(minutes: 1);
    final container = await start(tester, pace: (start: long, picture: long));
    await settle(tester);
    expect(painted, isEmpty);

    // Ends the wait that is under way, and those between the pictures.
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    await settle(tester);
    expect(phone.updates, 1);

    // Such as a night that ends while the app is hidden.
    await container
        .read(innRepositoryProvider)
        .change((inn) => inn.rename('The Sleepy Bat'));
    await settle(tester);
    expect(phone.updates, 2);
    expect(phone.content!.title, 'The Sleepy Bat');

    // Back on the screen it waits again.
    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await container
        .read(innRepositoryProvider)
        .change((inn) => inn.rename('The Loud Bat'));
    await settle(tester);
    expect(phone.updates, 2);
    for (var i = 0; i <= DayPhase.values.length; i++) {
      await tester.pump(long);
      await settle(tester);
    }
    expect(phone.updates, 3);
  });

  testWidgets('can be hidden just as a wait runs out', (tester) async {
    const long = Duration(minutes: 1);
    void Function()? runOut;
    await runZoned(
      () => start(tester, pace: (start: long, picture: long)),
      zoneSpecification: ZoneSpecification(
        createTimer: (_, parent, zone, time, callback) {
          if (time == long) runOut = callback;
          return parent.createTimer(zone, time, callback);
        },
      ),
    );
    await settle(tester);
    expect(phone.updates, 0);

    tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    // On a phone, a timer that is due can come before the microtasks of a
    // message from Android. The test's own clock always runs those first.
    runOut!();
    await settle(tester);
    expect(tester.takeException(), isNull);
    expect(phone.updates, 1);
  });

  testWidgets('keeps the inn for a widget that comes later', (tester) async {
    final container = await start(tester, isPlaced: false);
    await settle(tester);
    expect(container.read(homeWidgetKeeperProvider), WidgetUpdate.notPlaced);
    expect(phone.content, isNotNull);
  });

  testWidgets('stops drawing on a phone without widgets', (tester) async {
    final container = await start(tester, isSupported: false);
    await settle(tester);
    painted.clear();
    await container
        .read(innRepositoryProvider)
        .change((inn) => inn.hurt(AreaId.lobby, 40));
    await settle(tester);
    expect(painted, isEmpty);
  });

  testWidgets('reports a failure and tries again on return', (tester) async {
    failure = StateError('no memory');
    await start(tester);
    await settle(tester);
    expect(tester.takeException(), isStateError);
    expect(phone.content, isNull);

    failure = null;
    leaveAndReturn(tester, const Duration(minutes: 1));
    await settle(tester);
    expect(phone.content, isNotNull);
  });

  testWidgets('dresses up for a festival, and stops when it is over', (
    tester,
  ) async {
    // 16:00 in India on the last day but one.
    now = DateTime.utc(2027, 1, 5, 10, 30);
    await start(tester, calendar: () => testCalendar);
    await settle(tester);
    expect(events, {'long_night_fair', null});
    const dressed = 'It is dressed up for Long Night Fair.';
    expect(phone.content!.label, endsWith(dressed));

    // 23:59 on the last day, and a minute later.
    now = DateTime.utc(2027, 1, 6, 18, 29);
    expect(phone.content!.label, endsWith(dressed));
    final festive = phone.picture;
    now = DateTime.utc(2027, 1, 6, 18, 30);
    expect(phone.content!.label, isNot(contains(dressed)));
    expect(phone.picture, isNot(same(festive)));
  });

  testWidgets('can do without a broken festival calendar', (tester) async {
    await start(tester, calendar: () => throw const FormatException('broken'));
    await settle(tester);
    expect(tester.takeException(), isFormatException);
    expect(phone.content!.title, 'Night Inn');
    expect(events, {null});
  });
}
