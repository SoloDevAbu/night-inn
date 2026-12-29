import 'package:flutter/widgets.dart';
import 'package:night_inn/design/night_palette.dart';
import 'package:night_inn/design/pixel_metrics.dart';
import 'package:night_inn/design/pixel_snap.dart';
import 'package:night_inn/design/pixel_tappable.dart';
import 'package:night_inn/design/pixel_text.dart';

/// Replaces the soft overscroll glow and round scrollbar with square ones.
class PixelScrollBehavior extends ScrollBehavior {
  const new();

  @override
  Widget buildOverscrollIndicator(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) => child;

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    if (axisDirectionToAxis(details.direction) == Axis.horizontal) return child;
    return RawScrollbar(
      controller: details.controller,
      thumbColor: NightPalette.controlEdge,
      thickness: PixelMetrics.unitOf(context) * 2,
      fadeDuration: Duration.zero,
      child: child,
    );
  }
}

/// A scrolling list with a line between rows. Rows are built as they appear.
class PixelListView extends StatelessWidget {
  const new({
    required this.itemCount,
    required this.itemBuilder,
    super.key,
    this.controller,
    this.padding = EdgeInsets.zero,
  });

  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final ScrollController? controller;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    return PixelSnap(
      child: ScrollConfiguration(
        behavior: const PixelScrollBehavior(),
        child: ListView.separated(
          controller: controller,
          padding: padding,
          itemCount: itemCount,
          itemBuilder: itemBuilder,
          separatorBuilder: (context, _) => const PixelDivider(),
        ),
      ),
    );
  }
}

class PixelDivider extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: NightPalette.panelLight,
    child: SizedBox(
      height: PixelMetrics.unitOf(context),
      width: double.infinity,
    ),
  );
}

/// One row of a list. With [onTap] the whole row is a single button, so do not
/// put another control inside it; without, it only shows its content.
class PixelListRow extends StatelessWidget {
  const new({
    required this.title,
    super.key,
    this.subtitle,
    this.leading,
    this.value,
    this.trailing,
    this.onTap,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;

  /// A short text at the end, such as a price. Below the title if the user's
  /// text is large, or there would be no room left for the title.
  final PixelText? value;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final content = PixelRowContent(
      title: title,
      subtitle: subtitle,
      leading: leading,
      value: value,
      trailing: trailing,
    );
    if (onTap == null) return content;
    return PixelTappable(
      onPressed: onTap,
      builder: (context, state) =>
          PixelRowHighlight(state: state, child: content),
    );
  }
}

/// Shows that a row is pressed or has keyboard focus.
class PixelRowHighlight extends StatelessWidget {
  const new({required this.state, required this.child, super.key});

  final PixelTapState state;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final edge = BorderSide(
      color: state.focused ? NightPalette.star : const Color(0x00000000),
      width: PixelMetrics.unitOf(context),
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        color: state.pressed ? NightPalette.panelShade : null,
        border: Border.fromBorderSide(edge),
      ),
      child: child,
    );
  }
}

/// The layout of a list row, without any behavior.
class PixelRowContent extends StatelessWidget {
  const new({
    required this.title,
    super.key,
    this.subtitle,
    this.leading,
    this.value,
    this.trailing,
    this.enabled = true,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;

  /// A short text at the end, such as a price. Below the title if the user's
  /// text is large, or there would be no room left for the title.
  final PixelText? value;
  final Widget? trailing;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final subtitle = this.subtitle;
    final isBelow = PixelMetrics.hasLargeText(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const EdgeInsets.all(PixelMetrics.gapSmall),
        child: Row(
          children: [
            if (leading case final leading?) ...[
              leading,
              const SizedBox(width: PixelMetrics.gap),
            ],
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PixelText(
                    title,
                    style: PixelTextStyle.label,
                    color: enabled
                        ? NightPalette.text
                        : NightPalette.controlEdge,
                  ),
                  if (subtitle != null)
                    PixelText(subtitle, color: NightPalette.textMuted),
                  if (isBelow) ?value,
                ],
              ),
            ),
            if (value case final value? when !isBelow) ...[
              const SizedBox(width: PixelMetrics.gap),
              value,
            ],
            if (trailing case final trailing?) ...[
              const SizedBox(width: PixelMetrics.gap),
              trailing,
            ],
          ],
        ),
      ),
    );
  }
}
