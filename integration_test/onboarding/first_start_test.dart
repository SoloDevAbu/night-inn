import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:night_inn/data/providers.dart';
import 'package:night_inn/features/blocking/blocking.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/onboarding/onboarding.dart';
import 'package:night_inn/features/permissions/permissions.dart';
import 'package:night_inn/main.dart' as app;

/// Covers the first start on a phone that has allowed nothing yet, with the
/// real settings, database and permission checks. Saying no to everything must
/// lead to a working app.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('a new user gets to their inn without allowing anything', (
    tester,
  ) async {
    Future<void> waitFor(Finder finder) async {
      for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(finder, findsWidgets);
    }

    Future<void> tap(String text) async {
      await waitFor(find.text(text));
      await tester.ensureVisible(find.text(text).last);
      await tester.pump();
      await tester.tap(find.text(text).last);
      await tester.pump(const Duration(milliseconds: 300));
    }

    /// Goes on to the page called [title], past whatever is asked before. What
    /// that is depends on the version of Android.
    Future<void> refuseUntil(String title) async {
      for (var i = 0; i < 100; i++) {
        await tester.pump(const Duration(milliseconds: 100));
        if (find.text(title).evaluate().isNotEmpty) return;
        final no = find.text('Not now').hitTestable();
        if (no.evaluate().isNotEmpty) await tester.tap(no);
      }
      fail('"$title" did not come');
    }

    await app.main();
    await tap('Show me around');
    // The usual bedtime.
    await tap('Save');
    await waitFor(find.text('What keeps you up?'));
    final container = ProviderScope.containerOf(
      tester.element(find.text('What keeps you up?')),
    );
    // Any id will do, because the list of apps differs from phone to phone.
    await container.read(chosenAppsProvider.notifier).set([
      'com.android.settings',
    ]);
    await waitFor(find.text('1 app chosen'));

    final needs = await container.read(permissionNeedsProvider.future);
    expect(
      needs.where((need) => need.isBlocking).map((need) => need.permission),
      containsAll([InnPermission.usageAccess, InnPermission.overlay]),
    );
    await tap('Next');
    await waitFor(find.byType(PermissionQuestion));
    await refuseUntil('Shall I wake you?');
    await tap('Next');
    await refuseUntil('Do you talk at night?');
    await tap('Next');
    await waitFor(find.text('Help the builders?'));
    await tap('Next');
    await tap('To my inn');

    await waitFor(find.byType(HomeScreen));
    expect(container.read(onboardingDoneProvider), isTrue);
    expect(await container.read(scheduleRepositoryProvider).load(), isNotNull);
    expect(tester.takeException(), isNull);
  });
}
