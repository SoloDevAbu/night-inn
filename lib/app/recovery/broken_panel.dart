import 'package:flutter/widgets.dart';
import 'package:night_inn/app/recovery/recovery_strings.dart';
import 'package:night_inn/design/design.dart';

/// Stands in for a part of a screen that failed to build, where Flutter would
/// show a grey box. The rest of the screen still works.
class BrokenPanel extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => Directionality(
    textDirection: TextDirection.ltr,
    // It may be in a list, which gives it no height of its own.
    child: LimitedBox(
      maxHeight: 160,
      maxWidth: 320,
      child: ColoredBox(
        color: NightPalette.panel,
        // Scrolls rather than overflows, because it can be of any size.
        child: Center(
          child: SingleChildScrollView(
            child: MediaQuery.maybeOf(context) == null
                ? null
                : const Padding(
                    padding: EdgeInsets.all(PixelMetrics.gapSmall),
                    child: PixelText(
                      RecoveryStrings.brokenPart,
                      textAlign: TextAlign.center,
                    ),
                  ),
          ),
        ),
      ),
    ),
  );
}
