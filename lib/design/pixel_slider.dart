import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:night_inn/design/design_strings.dart';
import 'package:night_inn/design/night_palette.dart';
import 'package:night_inn/design/pixel_canvas.dart';
import 'package:night_inn/design/pixel_metrics.dart';
import 'package:night_inn/design/pixel_touch.dart';

/// Picks a value between [min] and [max] in equal steps. A null [onChanged]
/// disables it.
class PixelSlider extends StatefulWidget {
  const new({
    required this.value,
    required this.onChanged,
    required this.semanticLabel,
    super.key,
    this.onChangeEnd,
    this.min = 0,
    this.max = 1,
    this.divisions = 10,
    this.formatValue,
  }) : assert(max > min, 'max must be above min'),
       assert(divisions > 0, 'needs at least one step');

  final double value;

  /// Called for every step while dragging.
  final ValueChanged<double>? onChanged;

  /// Called once when the user lets go. Save the value here. Not
  /// called for a drag that is cut short because the slider was disabled.
  final ValueChanged<double>? onChangeEnd;
  final double min;
  final double max;
  final int divisions;
  final String semanticLabel;

  /// Turns a value into words for screen readers. A percentage by default.
  final String Function(double value)? formatValue;

  @override
  State<PixelSlider> createState() => _PixelSliderState();
}

class _PixelSliderState extends State<PixelSlider> {
  static const _thumbColumns = 9;

  bool _focused = false;

  /// The step last reported in this drag, because the parent may not have
  /// rebuilt between two movements.
  int? _dragStep;

  bool get _enabled => widget.onChanged != null;

  int get _step {
    final fraction = (widget.value - widget.min) / (widget.max - widget.min);
    return (fraction.clamp(0.0, 1.0) * widget.divisions).round();
  }

  double _valueAt(int step) => step == widget.divisions
      ? widget.max
      : widget.min + (widget.max - widget.min) * step / widget.divisions;

  String _describe(int step) {
    final format = widget.formatValue;
    return format == null
        ? DesignStrings.percent((step * 100 / widget.divisions).round())
        : format(_valueAt(step));
  }

  @override
  void didUpdateWidget(PixelSlider oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Its gesture is gone, so nothing else will end this drag.
    if (!_enabled) _dragStep = null;
  }

  void _drag(double x, double width, double unit) {
    final thumb = _thumbColumns * unit;
    final fraction = (x - thumb / 2) / (width - thumb);
    final step = (fraction.clamp(0.0, 1.0) * widget.divisions).round();
    if (step != (_dragStep ?? _step)) {
      PixelTouchScope.report(context, PixelTouch.step);
      widget.onChanged?.call(_valueAt(step));
    }
    _dragStep = step;
  }

  void _endDrag() {
    final step = _dragStep;
    _dragStep = null;
    if (step != null) widget.onChangeEnd?.call(_valueAt(step));
  }

  void _nudge(int by) {
    final step = (_step + by).clamp(0, widget.divisions);
    if (!_enabled || step == _step) return;
    PixelTouchScope.report(context, PixelTouch.step);
    widget.onChanged?.call(_valueAt(step));
    widget.onChangeEnd?.call(_valueAt(step));
  }

  @override
  Widget build(BuildContext context) {
    final unit = PixelMetrics.unitOf(context);
    final step = _step;
    final canIncrease = _enabled && step < widget.divisions;
    final canDecrease = _enabled && step > 0;
    return Semantics(
      container: true,
      slider: true,
      enabled: _enabled,
      label: widget.semanticLabel,
      value: _describe(step),
      increasedValue: canIncrease ? _describe(step + 1) : null,
      decreasedValue: canDecrease ? _describe(step - 1) : null,
      onIncrease: canIncrease ? () => _nudge(1) : null,
      onDecrease: canDecrease ? () => _nudge(-1) : null,
      child: FocusableActionDetector(
        enabled: _enabled,
        onShowFocusHighlight: (focused) => setState(() => _focused = focused),
        // Up and down stay free for moving to another control.
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.arrowRight): _NudgeIntent(1),
          SingleActivator(LogicalKeyboardKey.arrowLeft): _NudgeIntent(-1),
        },
        actions: {
          _NudgeIntent: CallbackAction<_NudgeIntent>(
            onInvoke: (intent) {
              _nudge(intent.by);
              return null;
            },
          ),
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              // On release, not on touch, so scrolling past changes nothing.
              onTapUp: !_enabled
                  ? null
                  : (details) {
                      _drag(details.localPosition.dx, width, unit);
                      _endDrag();
                    },
              onHorizontalDragStart: !_enabled
                  ? null
                  : (details) => _drag(details.localPosition.dx, width, unit),
              onHorizontalDragUpdate: !_enabled
                  ? null
                  : (details) => _drag(details.localPosition.dx, width, unit),
              onHorizontalDragEnd: !_enabled ? null : (_) => _endDrag(),
              child: CustomPaint(
                size: Size(width, PixelMetrics.minTarget),
                painter: _SliderPainter(
                  fraction: step / widget.divisions,
                  enabled: _enabled,
                  focused: _focused && _enabled,
                  unit: unit,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _NudgeIntent extends Intent {
  const new(this.by);

  final int by;
}

class _SliderPainter extends CustomPainter {
  const new({
    required this.fraction,
    required this.enabled,
    required this.focused,
    required this.unit,
  });

  static const _trackRows = 6;
  static const _thumbRows = 14;

  final double fraction;
  final bool enabled;
  final bool focused;
  final double unit;

  @override
  void paint(Canvas canvas, Size size) {
    const thumbColumns = _PixelSliderState._thumbColumns;
    final columns = (size.width / unit + 0.01).floor();
    final rows = (size.height / unit + 0.01).floor();
    if (columns < thumbColumns) return;
    final trackY = (rows - _trackRows) ~/ 2;
    final thumbX = ((columns - thumbColumns) * fraction).round();
    PixelCanvas(canvas, scale: unit)
      ..frame(
        0,
        trackY,
        columns,
        _trackRows,
        const PixelFrameColors(
          fill: NightPalette.panelShade,
          light: NightPalette.outline,
          shade: NightPalette.panelShade,
          outline: NightPalette.controlEdge,
        ),
      )
      ..rect(
        1,
        trackY + 1,
        thumbX,
        _trackRows - 2,
        enabled ? NightPalette.action : NightPalette.panelLight,
      )
      ..frame(
        thumbX,
        (rows - _thumbRows) ~/ 2,
        thumbColumns,
        _thumbRows,
        PixelFrameColors(
          fill: enabled ? NightPalette.star : NightPalette.starDim,
          light: enabled ? NightPalette.moon : NightPalette.starDim,
          shade: enabled ? NightPalette.controlEdge : NightPalette.starDim,
          outline: focused ? NightPalette.action : NightPalette.outline,
        ),
        lip: 1,
      );
  }

  @override
  bool shouldRepaint(_SliderPainter oldDelegate) =>
      oldDelegate.fraction != fraction ||
      oldDelegate.enabled != enabled ||
      oldDelegate.focused != focused ||
      oldDelegate.unit != unit;
}
