import 'package:night_inn/app/start.dart';
import 'package:night_inn/features/health/health.dart';

/// Android passes [arguments] only when it opens a page of its own that is not
/// the app.
Future<void> main([List<String> arguments = const []]) async =>
    arguments.contains(healthPrivacyArgument)
    ? startHealthPrivacy()
    : await startNightInn();
