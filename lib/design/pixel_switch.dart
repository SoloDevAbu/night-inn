import 'package:flutter/widgets.dart';
import 'package:night_inn/design/night_palette.dart';
import 'package:night_inn/design/pixel_canvas.dart';
import 'package:night_inn/design/pixel_icon.dart';
import 'package:night_inn/design/pixel_list.dart';
import 'package:night_inn/design/pixel_metrics.dart';
import 'package:night_inn/design/pixel_tappable.dart';

/// An on and off switch. In a list, use [PixelSwitchRow] instead, so the whole
/// row can be tapped. A null [onChanged] disables it.
class PixelSwitch extends StatelessWidget {
  const new({
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
    super.key,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    return PixelTappable(
      onPressed: onChanged == null ? null : () => onChanged(!value),
      semanticLabel: semanticLabel,
      toggled: value,
      builder: (context, state) => ConstrainedBox(
        constraints: const BoxConstraints(
          minWidth: PixelMetrics.minTarget,
          minHeight: PixelMetrics.minTarget,
        ),
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: _SwitchArt(value: value, state: state),
        ),
      ),
    );
  }
}

/// A list row that is one big switch.
class PixelSwitchRow extends StatelessWidget {
  const new({
    required this.title,
    required this.value,
    required this.onChanged,
    super.key,
    this.subtitle,
    this.leading,
  });

  final String title;
  final String? subtitle;
  final Widget? leading;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final onChanged = this.onChanged;
    return PixelTappable(
      onPressed: onChanged == null ? null : () => onChanged(!value),
      toggled: value,
      builder: (context, state) => PixelRowHighlight(
        state: state,
        child: PixelRowContent(
          title: title,
          subtitle: subtitle,
          leading: leading,
          enabled: state.enabled,
          trailing: _SwitchArt(value: value, state: state),
        ),
      ),
    );
  }
}

class _SwitchArt extends StatelessWidget {
  const new({required this.value, required this.state});

  final bool value;
  final PixelTapState state;

  @override
  Widget build(BuildContext context) {
    final unit = PixelMetrics.unitOf(context);
    return CustomPaint(
      size: Size(_SwitchPainter.columns * unit, _SwitchPainter.rows * unit),
      painter: _SwitchPainter(value: value, state: state, unit: unit),
    );
  }
}

class _SwitchPainter extends CustomPainter {
  const new({required this.value, required this.state, required this.unit});

  static const columns = 24;
  static const rows = 13;
  static const _thumb = 11;

  final bool value;
  final PixelTapState state;
  final double unit;

  @override
  void paint(Canvas canvas, Size size) {
    final isOn = value && state.enabled;
    final edge = state.focused ? NightPalette.star : NightPalette.controlEdge;
    final track = PixelFrameColors(
      fill: isOn ? NightPalette.good : NightPalette.panelShade,
      light: isOn ? NightPalette.goodShade : NightPalette.outline,
      shade: isOn ? NightPalette.good : NightPalette.panelShade,
      outline: edge,
    );
    final thumb = PixelFrameColors(
      fill: state.enabled ? NightPalette.star : NightPalette.starDim,
      light: state.enabled ? NightPalette.moon : NightPalette.starDim,
      shade: state.enabled ? NightPalette.controlEdge : NightPalette.starDim,
      outline: NightPalette.outline,
    );
    final thumbX = value ? columns - _thumb - 1 : 1;
    final art = PixelCanvas(canvas, scale: unit)
      ..frame(0, 0, columns, rows, track)
      ..frame(thumbX, 1, _thumb, _thumb, thumb);
    // A mark as well as a color, for people who cannot tell the colors apart.
    if (value) {
      art.sprite(thumbX + 2, 2, PixelGlyph.check.rows, const {
        '#': NightPalette.outline,
      });
    }
  }

  @override
  bool shouldRepaint(_SwitchPainter oldDelegate) =>
      oldDelegate.value != value ||
      oldDelegate.state != state ||
      oldDelegate.unit != unit;
}
