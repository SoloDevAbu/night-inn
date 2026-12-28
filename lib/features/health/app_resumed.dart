import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Changes each time the user comes back to the app. Watch it to look again at
/// what they may have changed elsewhere, such as in Health Connect.
final appResumedProvider = NotifierProvider<AppResumed, int>(AppResumed.new);

final class AppResumed extends Notifier<int> {
  @override
  int build() {
    final listener = AppLifecycleListener(onResume: () => state++);
    ref.onDispose(listener.dispose);
    return 0;
  }
}
