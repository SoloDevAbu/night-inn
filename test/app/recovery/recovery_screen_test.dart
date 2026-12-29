import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ni_alarm/ni_alarm.dart';
import 'package:ni_blocking/ni_blocking_fake.dart';
import 'package:night_inn/app/night_inn_app.dart';
import 'package:night_inn/app/recovery/app_starter.dart';
import 'package:night_inn/app/recovery/broken_panel.dart';
import 'package:night_inn/app/recovery/recovery_app.dart';
import 'package:night_inn/app/recovery/recovery_screen.dart';
import 'package:night_inn/app/recovery/recovery_strings.dart';
import 'package:night_inn/app/recovery/started_app.dart';
import 'package:night_inn/data/db/app_database.dart';
import 'package:night_inn/data/settings/settings_store.dart';

import '../../support/accessibility.dart';
import 'support.dart';

final class _LockedBlocker extends FakeAppBlocker {
  new({required super.now});

  bool isUnlocked = false;

  @override
  Future<void> emergencyUnlock() async => isUnlocked = true;
}

void main() {
  final day = DateTime(2026, 12, 27, 7);

  /// Lets real files and streams answer, which stand still in a widget test.
  Future<void> pumpUntil(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await tester.pump(const Duration(milliseconds: 20));
    }
    expect(finder, findsOneWidget);
  }

  Future<void> show(
    WidgetTester tester,
    Stuck stuck, {
    AppStarter? starter,
    double textScale = 1,
    Size size = const Size(360, 780),
  }) async {
    tester.view.devicePixelRatio = 2;
    tester.view.physicalSize = size * 2;
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    watchAccessibility(tester);
    await tester.pumpWidget(
      RecoveryApp(
        starter: starter ?? TestPhone().newStarter(),
        stuck: stuck,
        onResult: (_) {},
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the damaged inn offers its copy', (tester) async {
    await show(tester, Stuck(StartProblem.innDamaged, copyMadeAt: day));
    await expectLater(
      find.byType(RecoveryScreen),
      matchesGoldenFile('goldens/inn_damaged.png'),
    );
    await tester.tap(find.text('Bring back the inn of 27 December'));
    await tester.pumpAndSettle();
    expect(find.text(RecoveryStrings.bringBackTitle), findsOneWidget);
  });

  testWidgets('repeated crashes offer the basics', (tester) async {
    await show(tester, const Stuck(StartProblem.keepsClosing));
    await expectLater(
      find.byType(RecoveryScreen),
      matchesGoldenFile('goldens/keeps_closing.png'),
    );
  });

  testWidgets('only a damaged inn or settings can be replaced', (tester) async {
    for (final problem in StartProblem.values) {
      await show(tester, Stuck(problem));
      Matcher onlyIf(bool isIt) => isIt ? findsOneWidget : findsNothing;
      expect(
        find.text(RecoveryStrings.newInn),
        onlyIf(problem == StartProblem.innDamaged),
      );
      expect(
        find.text(RecoveryStrings.newSettings),
        onlyIf(problem == StartProblem.settings),
      );
      expect(find.textContaining('Bring back'), findsNothing);
    }
  });

  testWidgets('everything can be reached with the largest text', (
    tester,
  ) async {
    for (final problem in StartProblem.values) {
      await show(
        tester,
        Stuck(problem, copyMadeAt: day, appsAreOpen: false),
        textScale: 2,
        size: const Size(320, 480),
      );
      await tester.scrollUntilVisible(find.text(RecoveryStrings.unlock), 100);
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('apps that stayed blocked can be unlocked', (tester) async {
    final phone = TestPhone();
    final blocker = _LockedBlocker(now: () => phone.now);
    await show(
      tester,
      const Stuck(StartProblem.settings, appsAreOpen: false),
      starter: phone.newStarter(blocker: blocker),
    );
    await tester.ensureVisible(find.text(RecoveryStrings.unlock));
    await tester.tap(find.text(RecoveryStrings.unlock));
    await tester.pumpAndSettle();
    expect(blocker.isUnlocked, isTrue);
    expect(find.text(RecoveryStrings.appsOpen), findsOneWidget);
    expect(find.text(RecoveryStrings.unlock), findsNothing);
  });

  testWidgets('a ringing alarm can be snoozed and stopped', (tester) async {
    final phone = TestPhone();
    phone.alarm.toInstant = (_) => wakeTime;
    await phone.alarm.schedule(
      AlarmPlan(
        nightId: 'night-1',
        wakeAt: WallTime(2026, 12, 29, 6, 0),
        text: AlarmText(title: '', stopLabel: '', snoozeLabel: ''),
      ),
    );
    void comeBack() => tester.binding
      ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
      ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);

    await show(
      tester,
      const Stuck(StartProblem.unknown),
      starter: phone.newStarter(),
    );
    await pumpUntil(tester, find.text(RecoveryStrings.alarmSet));

    phone.now = wakeTime;
    comeBack();
    await pumpUntil(tester, find.text(RecoveryStrings.alarmSnooze));
    await tester.tap(find.text(RecoveryStrings.alarmSnooze));
    await pumpUntil(tester, find.text(RecoveryStrings.alarmSet));

    phone.now = wakeTime.add(const Duration(minutes: 9));
    comeBack();
    await pumpUntil(tester, find.text(RecoveryStrings.alarmStop));
    await tester.tap(find.text(RecoveryStrings.alarmStop));
    await tester.pump();
    final status = await tester.runAsync(() => phone.alarm.statuses().first);
    expect(status!.stoppedAt, phone.now);
  });

  testWidgets('trying again shows that it failed, then opens the app', (
    tester,
  ) async {
    final phone = TestPhone();
    var isBroken = true;
    final starter = phone.newStarter(
      openSettings: () async => isBroken
          ? throw PlatformException(code: 'broken')
          : await SettingsStore.open(),
      openDatabase: AppDatabase.open,
    );
    final first = await tester.runAsync(starter.start);
    watchAccessibility(tester);
    await tester.pumpWidget(StartedApp(starter: starter, first: first!));
    await tester.pump();

    await tester.tap(find.text(RecoveryStrings.tryAgain));
    await pumpUntil(tester, find.text(RecoveryStrings.failed));
    await tester.pumpAndSettle(const Duration(seconds: 1));

    isBroken = false;
    await tester.tap(find.text(RecoveryStrings.tryAgain));
    await pumpUntil(tester, find.byType(NightInnApp));
    expect(find.byType(RecoveryScreen), findsNothing);

    // Then it breaks while it runs.
    starter.onStuck!(const Stuck(StartProblem.innDamaged));
    await tester.pump();
    await tester.pump();
    expect(find.byType(RecoveryScreen), findsOneWidget);
    await tester.pump(const Duration(seconds: 6));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 100)),
    );
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('a broken part of a screen fits anywhere', (tester) async {
    final before = ErrorWidget.builder;
    final handler = FlutterError.onError;
    final reported = <Object>[];
    FlutterError.onError = (details) => reported.add(details.exception);
    ErrorWidget.builder = (_) => const BrokenPanel();
    Widget broken() => Builder(builder: (_) => throw StateError('private'));
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: ListView(
          children: [
            broken(),
            Row(children: [broken()]),
            SizedBox(width: 20, height: 5, child: broken()),
          ],
        ),
      ),
    );
    ErrorWidget.builder = before;
    FlutterError.onError = handler;
    // Nothing overflows either.
    expect(reported, List.filled(3, isStateError));
    expect(find.text(RecoveryStrings.brokenPart), findsNWidgets(3));
    expect(find.textContaining('private'), findsNothing);
  });
}
