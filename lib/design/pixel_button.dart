import 'package:flutter/widgets.dart';
import 'package:night_inn/design/night_palette.dart';
import 'package:night_inn/design/pixel_canvas.dart';
import 'package:night_inn/design/pixel_icon.dart';
import 'package:night_inn/design/pixel_metrics.dart';
import 'package:night_inn/design/pixel_panel.dart';
import 'package:night_inn/design/pixel_tappable.dart';
import 'package:night_inn/design/pixel_text.dart';

enum PixelButtonKind {
  /// The main thing to do on a screen.
  primary(
    PixelFrameColors(
      fill: NightPalette.action,
      light: NightPalette.actionLight,
      shade: NightPalette.actionShade,
      outline: NightPalette.outline,
    ),
    NightPalette.outline,
  ),
  secondary(
    PixelFrameColors(
      fill: NightPalette.wall,
      light: NightPalette.starDim,
      shade: NightPalette.wallShade,
      outline: NightPalette.outline,
    ),
    NightPalette.text,
  ),

  /// Deletes something or cannot be undone.
  danger(
    PixelFrameColors(
      fill: NightPalette.danger,
      light: NightPalette.dangerLight,
      shade: NightPalette.dangerShade,
      outline: NightPalette.outline,
    ),
    NightPalette.text,
  );

  new(this.colors, this.ink);

  static const disabledColors = PixelFrameColors(
    fill: NightPalette.panelShade,
    light: NightPalette.panel,
    shade: NightPalette.panelShade,
    outline: NightPalette.outline,
  );
  static const Color disabledInk = NightPalette.controlEdge;

  final PixelFrameColors colors;

  /// Color of the text and icon.
  final Color ink;
}

/// A raised button. A null [onPressed] disables it.
class PixelButton extends StatelessWidget {
  const new({
    required String this.label,
    required this.onPressed,
    super.key,
    this.kind = PixelButtonKind.primary,
    this.icon,
    this.semanticLabel,
    this.selected,
  }) : repeatWhileHeld = false;

  /// A square button without text, so [semanticLabel] has to describe it.
  const new icon({
    required PixelGlyph this.icon,
    required String this.semanticLabel,
    required this.onPressed,
    super.key,
    this.kind = PixelButtonKind.secondary,
    this.repeatWhileHeld = false,
  }) : label = null,
       selected = null;

  static const _lip = 2;

  final String? label;
  final VoidCallback? onPressed;
  final PixelButtonKind kind;
  final PixelGlyph? icon;
  final String? semanticLabel;

  /// Set when the button is one of several choices.
  final bool? selected;

  /// Keeps calling [onPressed] while a finger stays down.
  final bool repeatWhileHeld;

  @override
  Widget build(BuildContext context) {
    final unit = PixelMetrics.unitOf(context);
    final label = this.label;
    final icon = this.icon;
    return PixelTappable(
      onPressed: onPressed,
      semanticLabel: semanticLabel,
      selected: selected,
      repeatWhileHeld: repeatWhileHeld,
      builder: (context, state) {
        final colors = state.enabled
            ? kind.colors
            : PixelButtonKind.disabledColors;
        final ink = state.enabled ? kind.ink : PixelButtonKind.disabledInk;
        final sunk = state.pressed ? _lip : 0;
        return CustomPaint(
          painter: PixelFramePainter(
            unit: unit,
            colors: state.focused ? _withFocusRing(colors) : colors,
            top: sunk,
            lip: _lip - sunk,
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minWidth: PixelMetrics.minTarget,
              minHeight: PixelMetrics.minTarget,
            ),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                label == null ? 0 : PixelMetrics.gap,
                unit * (2 + sunk),
                label == null ? 0 : PixelMetrics.gap,
                unit * (2 + _lip - sunk),
              ),
              child: Center(
                widthFactor: 1,
                heightFactor: 1,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (icon != null) PixelIcon(icon, color: ink),
                    if (icon != null && label != null)
                      const SizedBox(width: PixelMetrics.gapSmall),
                    if (label != null)
                      Flexible(
                        child: PixelText(
                          label,
                          style: PixelTextStyle.label,
                          color: ink,
                          textAlign: TextAlign.center,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  static PixelFrameColors _withFocusRing(PixelFrameColors colors) =>
      PixelFrameColors(
        fill: colors.fill,
        light: colors.light,
        shade: colors.shade,
        outline: NightPalette.star,
      );
}
