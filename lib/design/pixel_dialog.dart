import 'package:flutter/widgets.dart';
import 'package:night_inn/design/design_strings.dart';
import 'package:night_inn/design/night_palette.dart';
import 'package:night_inn/design/pixel_button.dart';
import 'package:night_inn/design/pixel_list.dart';
import 'package:night_inn/design/pixel_metrics.dart';
import 'package:night_inn/design/pixel_panel.dart';
import 'package:night_inn/design/pixel_text.dart';

/// Shows [builder]'s dialog over the current screen and returns the value it
/// was closed with, or null if the user dismissed it.
Future<T?> showPixelDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool dismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: dismissible,
    barrierLabel: DesignStrings.closeDialog,
    barrierColor: NightPalette.barrier,
    transitionDuration: Duration.zero,
    pageBuilder: (context, _, _) => builder(context),
  );
}

/// Asks a yes or no question. Dismissing it counts as no.
Future<bool> showPixelConfirm({
  required BuildContext context,
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = DesignStrings.cancel,
  bool isDanger = false,
}) async {
  final confirmed = await showPixelDialog<bool>(
    context: context,
    builder: (context) => PixelDialog(
      title: title,
      actions: [
        PixelButton(
          label: confirmLabel,
          kind: isDanger ? PixelButtonKind.danger : PixelButtonKind.primary,
          onPressed: () => Navigator.of(context).pop(true),
        ),
        PixelButton(
          label: cancelLabel,
          kind: PixelButtonKind.secondary,
          onPressed: () => Navigator.of(context).pop(false),
        ),
      ],
      child: PixelText(message),
    ),
  );
  return confirmed ?? false;
}

/// A titled panel in the middle of the screen. Its [actions] are stacked, so
/// long labels and large text always fit.
class PixelDialog extends StatelessWidget {
  const new({
    required this.title,
    required this.child,
    super.key,
    this.actions = const [],
  });

  final String title;
  final Widget child;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      // Keeps the dialog above the keyboard.
      padding: MediaQuery.viewInsetsOf(context),
      child: SafeArea(
        minimum: const EdgeInsets.all(PixelMetrics.gap),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: PixelMetrics.maxContentWidth,
            ),
            child: Semantics(
              scopesRoute: true,
              namesRoute: true,
              explicitChildNodes: true,
              label: title,
              child: ScrollConfiguration(
                behavior: const PixelScrollBehavior(),
                child: SingleChildScrollView(
                  child: PixelPanel(
                    title: title,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        child,
                        for (final (index, action) in actions.indexed)
                          Padding(
                            padding: EdgeInsets.only(
                              top: index == 0
                                  ? PixelMetrics.gap
                                  : PixelMetrics.gapSmall,
                            ),
                            child: action,
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
