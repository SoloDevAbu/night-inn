import 'package:flutter/widgets.dart';
import 'package:night_inn/design/design_strings.dart';
import 'package:night_inn/design/night_palette.dart';
import 'package:night_inn/design/pixel_button.dart';
import 'package:night_inn/design/pixel_icon.dart';
import 'package:night_inn/design/pixel_list.dart';
import 'package:night_inn/design/pixel_metrics.dart';
import 'package:night_inn/design/pixel_snap.dart';
import 'package:night_inn/design/pixel_text.dart';

/// A full screen with a title, and a back button if there is a screen to go
/// back to. [child] gets the space that is left and scrolls by itself.
class PixelScreen extends StatelessWidget {
  const new({required this.title, required this.child, super.key});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: title,
      child: ColoredBox(
        color: NightPalette.skyTop,
        child: Padding(
          // Keeps the end of the screen above the keyboard.
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: SafeArea(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  maxWidth: PixelMetrics.maxContentWidth,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(PixelMetrics.gapSmall),
                      child: Row(
                        children: [
                          if (Navigator.canPop(context)) ...[
                            PixelButton.icon(
                              icon: PixelGlyph.left,
                              semanticLabel: DesignStrings.back,
                              onPressed: () => Navigator.maybePop(context),
                            ),
                            const SizedBox(width: PixelMetrics.gap),
                          ],
                          Expanded(
                            child: Semantics(
                              container: true,
                              header: true,
                              child: PixelText(
                                title,
                                style: PixelTextStyle.title,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: PixelSnap(
                        child: ScrollConfiguration(
                          behavior: const PixelScrollBehavior(),
                          child: child,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
