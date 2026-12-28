import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:night_inn/design/design_strings.dart';
import 'package:night_inn/design/night_palette.dart';
import 'package:night_inn/design/pixel_button.dart';
import 'package:night_inn/design/pixel_canvas.dart';
import 'package:night_inn/design/pixel_metrics.dart';
import 'package:night_inn/design/pixel_panel.dart';
import 'package:night_inn/design/pixel_snap.dart';
import 'package:night_inn/design/pixel_text.dart';

/// One line of text that the user types, with its [label] above it.
class PixelTextField extends StatefulWidget {
  const new({
    required this.controller,
    required this.label,
    super.key,
    this.hint,
    this.error,
    this.enabled = true,
    this.autofocus = false,
    this.obscureText = false,
    this.autocorrect = true,
    this.keyboardType = TextInputType.text,
    this.textInputAction = TextInputAction.done,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints = const [],
    this.inputFormatters = const [],
    this.onChanged,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final String label;

  /// An example, shown while the field is empty.
  final String? hint;

  /// What is wrong with the text, shown below it.
  final String? error;
  final bool enabled;
  final bool autofocus;
  final bool obscureText;

  /// Turn off for codes and email addresses. Also turns off suggestions.
  final bool autocorrect;
  final TextInputType keyboardType;
  final TextInputAction textInputAction;
  final TextCapitalization textCapitalization;
  final Iterable<String> autofillHints;
  final List<TextInputFormatter> inputFormatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<PixelTextField> createState() => _PixelTextFieldState();
}

class _PixelTextFieldState extends State<PixelTextField>
    implements TextSelectionGestureDetectorBuilderDelegate {
  final FocusNode _focus = FocusNode();
  late final _gestures = TextSelectionGestureDetectorBuilder(delegate: this);

  bool _showHandles = false;

  @override
  final GlobalKey<EditableTextState> editableTextKey = GlobalKey();

  @override
  bool get forcePressEnabled => false;

  @override
  bool get selectionEnabled => widget.enabled;

  @override
  void initState() {
    super.initState();
    _focus
      ..canRequestFocus = widget.enabled
      ..addListener(_onFocusChange);
  }

  @override
  void didUpdateWidget(PixelTextField oldWidget) {
    super.didUpdateWidget(oldWidget);
    _focus.canRequestFocus = widget.enabled;
  }

  @override
  void dispose() {
    _focus
      ..removeListener(_onFocusChange)
      ..dispose();
    super.dispose();
  }

  void _onFocusChange() => setState(() {});

  /// Handles are for fingers, so typing and a mouse hide them.
  void _onSelectionChanged(TextSelection _, SelectionChangedCause? cause) {
    final show =
        _gestures.shouldShowSelectionToolbar &&
        cause != null &&
        cause != SelectionChangedCause.keyboard &&
        (cause == SelectionChangedCause.longPress ||
            widget.controller.text.isNotEmpty);
    if (show != _showHandles) setState(() => _showHandles = show);
  }

  @override
  Widget build(BuildContext context) {
    final error = widget.error;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // The field itself carries the label for screen readers.
        ExcludeSemantics(
          child: PixelText(widget.label, style: PixelTextStyle.label),
        ),
        const SizedBox(height: PixelMetrics.gapSmall),
        Semantics(
          container: true,
          enabled: widget.enabled,
          label: widget.label,
          hint: widget.hint,
          onTap: widget.enabled
              ? () => editableTextKey.currentState?.requestKeyboard()
              : null,
          child: IgnorePointer(
            ignoring: !widget.enabled,
            child: _gestures.buildGestureDetector(
              behavior: HitTestBehavior.opaque,
              child: _buildBox(context),
            ),
          ),
        ),
        if (error != null)
          Padding(
            padding: const EdgeInsets.only(top: PixelMetrics.gapSmall),
            child: Semantics(
              container: true,
              liveRegion: true,
              child: PixelText(error, color: NightPalette.lamp),
            ),
          ),
      ],
    );
  }

  Widget _buildBox(BuildContext context) {
    final unit = PixelMetrics.unitOf(context);
    return CustomPaint(
      painter: PixelFramePainter(
        unit: unit,
        colors: PixelFrameColors(
          fill: NightPalette.panelShade,
          light: NightPalette.outline,
          shade: NightPalette.panelShade,
          outline: switch (widget) {
            PixelTextField(enabled: false) => NightPalette.panelLight,
            _ when _focus.hasFocus => NightPalette.star,
            PixelTextField(error: _?) => NightPalette.lamp,
            _ => NightPalette.controlEdge,
          },
        ),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: PixelMetrics.minTarget),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: PixelMetrics.gapSmall + unit,
            vertical: PixelMetrics.gapSmall,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            heightFactor: 1,
            child: Stack(
              children: [
                _buildHint(),
                PixelSnap(child: _buildEditor(context, unit)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHint() => ValueListenableBuilder(
    valueListenable: widget.controller,
    builder: (context, value, _) => ExcludeSemantics(
      child: PixelText(
        value.text.isEmpty ? widget.hint ?? '' : '',
        color: NightPalette.textMuted,
        maxLines: 1,
      ),
    ),
  );

  Widget _buildEditor(BuildContext context, double unit) {
    const style = PixelTextStyle.body;
    return EditableText(
      key: editableTextKey,
      controller: widget.controller,
      focusNode: _focus,
      readOnly: !widget.enabled,
      autofocus: widget.autofocus,
      obscureText: widget.obscureText,
      autocorrect: widget.autocorrect,
      enableSuggestions: widget.autocorrect,
      keyboardType: widget.keyboardType,
      keyboardAppearance: Brightness.dark,
      textInputAction: widget.textInputAction,
      textCapitalization: widget.textCapitalization,
      autofillHints: widget.enabled ? widget.autofillHints : null,
      inputFormatters: widget.inputFormatters,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      onSelectionChanged: _onSelectionChanged,
      showSelectionHandles: _showHandles,
      style: style.resolve(
        widget.enabled ? NightPalette.text : NightPalette.controlEdge,
      ),
      textScaler: style.scalerOf(context),
      cursorColor: NightPalette.lamp,
      backgroundCursorColor: NightPalette.starDim,
      cursorWidth: unit,
      selectionColor: NightPalette.wall,
      // The gesture detector around the box already handles touches.
      rendererIgnoresPointer: true,
      selectionControls: _PixelSelectionHandles(unit),
      contextMenuBuilder: (context, editor) => _TextMenu(editor: editor),
    );
  }
}

/// Square handles for dragging the ends of a selection.
@immutable
class _PixelSelectionHandles extends EmptyTextSelectionControls
    with TextSelectionHandleControls {
  new(this.unit);

  static const _pixels = 9;

  final double unit;

  @override
  Size getHandleSize(double textLineHeight) => Size.square(_pixels * unit);

  @override
  Offset getHandleAnchor(TextSelectionHandleType type, double textLineHeight) =>
      switch (type) {
        TextSelectionHandleType.left => Offset(_pixels * unit, 0),
        TextSelectionHandleType.right => Offset.zero,
        TextSelectionHandleType.collapsed => Offset(_pixels * unit / 2, 0),
      };

  @override
  Widget buildHandle(
    BuildContext context,
    TextSelectionHandleType type,
    double textLineHeight, [
    VoidCallback? onTap,
  ]) => GestureDetector(
    onTap: onTap,
    child: CustomPaint(
      size: getHandleSize(textLineHeight),
      painter: PixelFramePainter(
        unit: unit,
        colors: PixelButtonKind.primary.colors,
      ),
    ),
  );

  // Two sets of handles are the same if they look the same. Otherwise every
  // rebuild while typing would create the selection overlay again.
  @override
  bool operator ==(Object other) =>
      other is _PixelSelectionHandles && other.unit == unit;

  @override
  int get hashCode => unit.hashCode;
}

/// Cut, copy, paste and select all. The system's other actions, such as web
/// search and share, send text out of the app, so they are left out.
class _TextMenu extends StatelessWidget {
  const new({required this.editor});

  static const Map<ContextMenuButtonType, String> _labels = {
    ContextMenuButtonType.cut: DesignStrings.cut,
    ContextMenuButtonType.copy: DesignStrings.copy,
    ContextMenuButtonType.paste: DesignStrings.paste,
    ContextMenuButtonType.selectAll: DesignStrings.selectAll,
  };

  final EditableTextState editor;

  @override
  Widget build(BuildContext context) {
    final buttons = [
      for (final item in editor.contextMenuButtonItems)
        if (_labels[item.type] case final label?)
          PixelButton(
            label: label,
            kind: PixelButtonKind.secondary,
            onPressed: item.onPressed,
          ),
    ];
    if (buttons.isEmpty) return const SizedBox.shrink();

    final anchors = editor.contextMenuAnchors;
    const margin = PixelMetrics.gapSmall;
    final corner = Offset(margin, MediaQuery.paddingOf(context).top + margin);
    // Clear of the handles, which hang below the text.
    final handle = editor.widget.selectionControls!.getHandleSize(0).height;
    return Padding(
      padding: EdgeInsets.fromLTRB(corner.dx, corner.dy, margin, margin),
      child: CustomSingleChildLayout(
        delegate: TextSelectionToolbarLayoutDelegate(
          anchorAbove: anchors.primaryAnchor - corner - const Offset(0, margin),
          anchorBelow:
              (anchors.secondaryAnchor ?? anchors.primaryAnchor) -
              corner +
              Offset(0, handle + margin),
        ),
        child: Wrap(children: buttons),
      ),
    );
  }
}
