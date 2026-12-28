import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

/// Opens screens where there is no `BuildContext`, such as when a startup
/// provider sees that the alarm was stopped:
///
/// ```dart
/// ref.read(routerProvider).go('/morning');
/// ```
///
/// Use `go` there, not `push`, because no screen may be open yet. Set at
/// startup.
final routerProvider = Provider<GoRouter>(
  (_) => throw StateError('Override routerProvider'),
);
