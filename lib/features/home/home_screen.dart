import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:night_inn/design/design.dart';
import 'package:night_inn/features/home/home_action.dart';

/// The inn, with the ways into the rest of the app below it.
class HomeScreen extends StatelessWidget {
  const new({required this.scene, required this.actions, super.key});

  final Widget scene;
  final List<HomeAction> actions;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      // Read out when the user comes back here, as on every other screen.
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: HomeStrings.title,
      child: ColoredBox(
        color: NightPalette.ground,
        child: LayoutBuilder(
          builder: (context, constraints) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: ClipRect(child: scene)),
              ConstrainedBox(
                // With many buttons or large text the menu scrolls, so the inn
                // never disappears.
                constraints: BoxConstraints(
                  maxHeight: constraints.maxHeight / 2,
                ),
                child: SafeArea(
                  top: false,
                  child: ScrollConfiguration(
                    behavior: const PixelScrollBehavior(),
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(PixelMetrics.gap),
                      child: Wrap(
                        alignment: WrapAlignment.center,
                        spacing: PixelMetrics.gapSmall,
                        runSpacing: PixelMetrics.gapSmall,
                        children: [
                          for (final action in actions)
                            PixelButton(
                              label: action.label,
                              icon: action.icon,
                              kind: action.kind,
                              onPressed: () => context.push(action.location),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

abstract final class HomeStrings {
  /// Only heard.
  static const title = 'Home';
}
