import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/feedback/feedback.dart';
import 'package:night_inn/features/home/home.dart';
import 'package:night_inn/features/settings/settings.dart';

class NightInnApp extends ConsumerWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final lessMotion = ref.watch(lessMotionProvider);
    return WidgetsApp.router(
      title: 'Night Inn',
      color: NightPalette.skyTop,
      debugShowCheckedModeBanner: false,
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) {
        final media = MediaQuery.of(context);
        return MediaQuery(
          // The app can ask for less motion than the phone, never for more.
          data: media.copyWith(
            disableAnimations: media.disableAnimations || lessMotion,
          ),
          child: PixelTouchScope(
            onTouch: (touch) {
              // It runs from the start, unless a test leaves it out.
              if (ref.read(feedbackProvider.exists)) {
                ref.read(feedbackProvider).touch(touch);
              }
            },
            child: child!,
          ),
        );
      },
    );
  }
}
