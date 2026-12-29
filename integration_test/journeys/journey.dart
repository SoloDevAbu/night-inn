import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/app/night_inn_app.dart';
import 'package:night_inn/app/start.dart';
import 'package:night_inn/data/app_folders.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/data/settings/setting_provider.dart';
import 'package:night_inn/features/home/home.dart';

/// The real app as a new user finds it, with the real clock, and what they do
/// in it.
final class Journey {
  new _(this._tester, this.container);

  /// Starts the app and skips the welcome, which has a test of its own.
  static Future<Journey> start(
    WidgetTester tester, {
    List<Override> overrides = const [],
  }) async => await show(
    tester,
    createAppContainer([
      appFoldersProvider.overrideWithValue(await AppFolders.find()),
      settingsStoreProvider.overrideWithValue(await SettingsStore.open()),
      ...overrides,
    ]),
  );

  /// Shows the app of [container] to a new user.
  static Future<Journey> show(
    WidgetTester tester,
    ProviderContainer container,
  ) async {
    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const NightInnApp(),
      ),
    );
    final journey = Journey._(tester, container);
    await journey.tap(find.text('Skip the tour'));
    await journey.see(find.byType(HomeScreen));
    return journey;
  }

  Future<void> expectNoError(String where) async {
    await wait(const Duration(milliseconds: 100));
    expect(_tester.takeException(), isNull, reason: where);
  }

  /// Closes the app, and fails if something went wrong on the way.
  Future<void> end() async {
    expect(_tester.takeException(), isNull);
    await _tester.pumpWidget(const SizedBox());
    final database = container.read(databaseProvider);
    container.dispose();
    await database.close();
  }

  final WidgetTester _tester;
  final ProviderContainer container;

  String get location => container.read(routerProvider).state.uri.path;

  Future<void> goTo(String location) async {
    container.read(routerProvider).go(location);
    await wait(const Duration(seconds: 1));
  }

  /// Lets the app go on for [time].
  Future<void> wait(Duration time) async {
    const step = Duration(milliseconds: 100);
    for (var left = time; left > Duration.zero; left -= step) {
      await _tester.pump(step);
    }
  }

  /// Waits until [isDone], for at most [patience]. Without [draws], it also
  /// works while another app is in front, when Android draws nothing of this
  /// one.
  Future<void> until(
    String what,
    bool Function() isDone, {
    Duration patience = const Duration(seconds: 20),
    bool draws = true,
  }) async {
    const step = Duration(milliseconds: 100);
    final deadline = DateTime.timestamp().add(patience);
    while (!isDone()) {
      if (DateTime.timestamp().isAfter(deadline)) {
        fail('Waited too long: $what. On screen: ${_texts()}');
      }
      draws ? await _tester.pump(step) : await Future<void>.delayed(step);
    }
  }

  Future<void> see(
    Finder finder, {
    Duration patience = const Duration(seconds: 20),
  }) =>
      until('$finder', () => finder.evaluate().isNotEmpty, patience: patience);

  /// Scrolls down until [finder] is there. Rows further down a list do not
  /// exist before.
  Future<void> scrollTo(Finder finder) async {
    for (var i = 0; i < 60 && finder.evaluate().isEmpty; i++) {
      await wait(const Duration(milliseconds: 100));
      final lists = find.byType(Scrollable).hitTestable();
      // The first moments are for the screen to load.
      if (i < 5 || lists.evaluate().isEmpty) continue;
      await _tester.drag(lists.last, const Offset(0, -200));
    }
    await see(finder, patience: Duration.zero);
  }

  /// Taps the last [finder], which is on the screen on top.
  Future<void> tap(Finder finder) async {
    await see(finder);
    await _tester.ensureVisible(finder.last);
    // A screen that is opening does not take a touch yet.
    await wait(const Duration(milliseconds: 500));
    await _tester.tap(finder.last);
    await wait(const Duration(milliseconds: 500));
  }

  /// Opens the inn for the night, and says no to whatever this version of
  /// Android has left to allow.
  Future<void> openInn() async {
    await tap(find.text('Open the Inn'));
    final close = find.text('Close the inn');
    final no = find.text('Not now');
    for (var i = 0; i < 100 && close.evaluate().isEmpty; i++) {
      await wait(const Duration(milliseconds: 200));
      if (no.hitTestable().evaluate().isNotEmpty) await tap(no.hitTestable());
    }
    await see(close, patience: Duration.zero);
  }

  /// Waits until the user is back in the app.
  Future<void> untilInFront() => until(
    'the app is in front',
    () => WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed,
    draws: false,
  );

  /// Scrolls every list on the screen to its end.
  Future<void> scrollThrough() async {
    for (var i = 0; i < 4; i++) {
      final lists = find.byType(Scrollable).hitTestable();
      if (lists.evaluate().isEmpty) return;
      await _tester.drag(lists.last, const Offset(0, -600));
      await wait(const Duration(milliseconds: 100));
    }
  }

  Future<void> type(String text) async {
    await see(find.byType(EditableText));
    await _tester.enterText(find.byType(EditableText).last, text);
    await wait(const Duration(milliseconds: 200));
  }

  static List<String> _texts() => [
    for (final element in find.byType(RichText).evaluate())
      (element.widget as RichText).text.toPlainText(),
  ];
}
