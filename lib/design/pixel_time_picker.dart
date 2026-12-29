import 'package:flutter/widgets.dart';
import 'package:night_inn/design/design_strings.dart';
import 'package:night_inn/design/night_palette.dart';
import 'package:night_inn/design/pixel_button.dart';
import 'package:night_inn/design/pixel_icon.dart';
import 'package:night_inn/design/pixel_metrics.dart';
import 'package:night_inn/design/pixel_text.dart';

/// Picks a time of day with up and down buttons that repeat while held. Shows
/// 12 or 24 hours, following the phone's setting.
class PixelTimePicker extends StatelessWidget {
  const new({
    required this.hour,
    required this.minute,
    required this.onChanged,
    super.key,
    this.minuteStep = 5,
    this.semanticLabel,
  }) : assert(hour >= 0 && hour < 24, 'hour must be 0 to 23'),
       assert(minute >= 0 && minute < 60, 'minute must be 0 to 59'),
       assert(
         minuteStep > 0 && 60 % minuteStep == 0,
         'minuteStep must divide an hour',
       );

  /// Always 0 to 23, whatever is shown.
  final int hour;
  final int minute;
  final void Function(int hour, int minute) onChanged;
  final int minuteStep;

  /// Says what the time is for, on a screen with several of them.
  final String? semanticLabel;

  String _part(String part) => switch (semanticLabel) {
    null => part,
    final whole => DesignStrings.partOf(whole, part),
  };

  @override
  Widget build(BuildContext context) {
    final is24Hour = MediaQuery.alwaysUse24HourFormatOf(context);
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: PixelMetrics.gap,
      runSpacing: PixelMetrics.gap,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _Spinner(
              label: _part(DesignStrings.hour),
              value: hour,
              next: (hour + 1) % 24,
              previous: (hour + 23) % 24,
              format: (hour) => _formatHour(hour, is24Hour: is24Hour),
              describe: (hour) => is24Hour
                  ? '$hour'
                  : '${_formatHour(hour, is24Hour: false)} ${_period(hour)}',
              onChanged: (hour) => onChanged(hour, minute),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: PixelMetrics.gapSmall),
              child: ExcludeSemantics(
                child: PixelText(':', style: PixelTextStyle.display),
              ),
            ),
            _Spinner(
              label: _part(DesignStrings.minute),
              value: minute,
              // Lands on whole steps, even from a minute between two of them.
              next: (minute ~/ minuteStep + 1) * minuteStep % 60,
              previous:
                  ((minute + minuteStep - 1) ~/ minuteStep - 1) *
                  minuteStep %
                  60,
              format: (minute) => '$minute'.padLeft(2, '0'),
              describe: (minute) => '$minute',
              onChanged: (minute) => onChanged(hour, minute),
            ),
          ],
        ),
        if (!is24Hour)
          IntrinsicWidth(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _periodButton(DesignStrings.am, isSelected: hour < 12),
                const SizedBox(height: PixelMetrics.gapSmall),
                _periodButton(DesignStrings.pm, isSelected: hour >= 12),
              ],
            ),
          ),
      ],
    );
  }

  Widget _periodButton(String label, {required bool isSelected}) => PixelButton(
    label: label,
    semanticLabel: _part(label),
    kind: isSelected ? PixelButtonKind.primary : PixelButtonKind.secondary,
    selected: isSelected,
    onPressed: () {
      if (!isSelected) onChanged((hour + 12) % 24, minute);
    },
  );

  static String _period(int hour) =>
      hour < 12 ? DesignStrings.am : DesignStrings.pm;

  static String _formatHour(int hour, {required bool is24Hour}) =>
      (is24Hour ? hour : (hour + 11) % 12 + 1).toString().padLeft(2, '0');
}

class _Spinner extends StatelessWidget {
  const new({
    required this.label,
    required this.value,
    required this.next,
    required this.previous,
    required this.format,
    required this.describe,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int next;
  final int previous;
  final String Function(int value) format;

  /// Words for screen readers.
  final String Function(int value) describe;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return IntrinsicWidth(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PixelButton.icon(
            icon: PixelGlyph.up,
            semanticLabel: DesignStrings.increase(label),
            repeatWhileHeld: true,
            onPressed: () => onChanged(next),
          ),
          Semantics(
            container: true,
            label: label,
            value: describe(value),
            increasedValue: describe(next),
            decreasedValue: describe(previous),
            onIncrease: () => onChanged(next),
            onDecrease: () => onChanged(previous),
            child: ExcludeSemantics(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: PixelMetrics.gapSmall,
                ),
                child: PixelText(
                  format(value),
                  style: PixelTextStyle.display,
                  color: NightPalette.moon,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
          PixelButton.icon(
            icon: PixelGlyph.down,
            semanticLabel: DesignStrings.decrease(label),
            repeatWhileHeld: true,
            onPressed: () => onChanged(previous),
          ),
        ],
      ),
    );
  }
}
