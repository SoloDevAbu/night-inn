import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/app/recovery/app_starter.dart';
import 'package:night_inn/app/recovery/broken_panel.dart';
import 'package:night_inn/app/recovery/started_app.dart';
import 'package:night_inn/app/registry.dart';
import 'package:night_inn/app/router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/home/home.dart';

/// Loads the little that the first frame needs, then shows the app. If that
/// fails, shows what the user can do about it.
Future<void> startNightInn() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerFontLicenses();
  // While developing, Flutter's own red screen says more.
  if (kReleaseMode) ErrorWidget.builder = (_) => const BrokenPanel();
  final starter = AppStarter()..watchErrors();
  runApp(StartedApp(starter: starter, first: await starter.start()));
}

/// Holds the state of the whole app and starts what runs without a screen.
///
/// Tests can replace [createRouter] and [startup].
ProviderContainer createAppContainer(
  List<Override> overrides, {
  GoRouter Function() createRouter = createAppRouter,
  List<ProviderListenable<Object?>>? startup,
}) {
  final container = ProviderContainer(
    overrides: [
      routerProvider.overrideWith((ref) {
        final router = createRouter();
        ref.onDispose(router.dispose);
        return router;
      }),
      ...overrides,
    ],
    observers: const [_FailureReporter()],
  );
  for (final provider in startup ?? startupProviders) {
    // Listening keeps it running. The reporter below handles its errors.
    container.listen(provider, (_, _) {}, onError: (_, _) {});
  }
  return container;
}

/// Riverpod keeps an error inside the provider, where nobody might look at it.
final class _FailureReporter extends ProviderObserver {
  const new();

  @override
  void providerDidFail(
    ProviderObserverContext context,
    Object error,
    StackTrace stackTrace,
  ) => FlutterError.reportError(
    FlutterErrorDetails(
      exception: error,
      stack: stackTrace,
      library: 'night_inn',
      context: ErrorDescription('while running a provider'),
    ),
  );
}
