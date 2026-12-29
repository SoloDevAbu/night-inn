import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:night_inn/design/pixel_icon.dart';
import 'package:night_inn/design/pixel_metrics.dart';
import 'package:night_inn/design/pixel_panel.dart';
import 'package:night_inn/design/pixel_text.dart';

/// The toast on screen in each overlay, so a new one can replace it.
final _current = Expando<OverlayEntry>('current toast');

/// Long enough for a slow reader: about 12 letters a second after a moment to
/// notice it, and never under 4 seconds.
Duration toastDuration(String message) =>
    Duration(milliseconds: math.max(4000, 1500 + message.length * 80));

/// Shows a short message near the bottom of the screen. It never blocks
/// touches, and a new message replaces the old one.
void showPixelToast(
  BuildContext context,
  String message, {
  PixelGlyph? icon,
  Duration? duration,
}) {
  final overlay = Overlay.of(context, rootOverlay: true);
  _remove(overlay, _current[overlay]);

  late final OverlayEntry entry;
  entry = OverlayEntry(
    builder: (context) => _Toast(
      message: message,
      icon: icon,
      duration: duration ?? toastDuration(message),
      onDone: () => _remove(overlay, entry),
    ),
  );
  _current[overlay] = entry;
  overlay.insert(entry);
}

void _remove(OverlayState overlay, OverlayEntry? entry) {
  if (entry == null || _current[overlay] != entry) return;
  _current[overlay] = null;
  entry
    ..remove()
    ..dispose();
}

class _Toast extends StatefulWidget {
  const new({
    required this.message,
    required this.icon,
    required this.duration,
    required this.onDone,
  });

  final String message;
  final PixelGlyph? icon;
  final Duration duration;
  final VoidCallback onDone;

  @override
  State<_Toast> createState() => _ToastState();
}

class _ToastState extends State<_Toast> {
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(widget.duration, widget.onDone);
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final icon = widget.icon;
    return IgnorePointer(
      child: Padding(
        padding: MediaQuery.viewInsetsOf(context),
        child: SafeArea(
          minimum: const EdgeInsets.all(PixelMetrics.gap),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                maxWidth: PixelMetrics.maxContentWidth,
              ),
              // Read aloud as soon as it appears.
              child: Semantics(
                container: true,
                liveRegion: true,
                child: PixelPanel(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (icon != null) ...[
                        PixelIcon(icon),
                        const SizedBox(width: PixelMetrics.gap),
                      ],
                      Flexible(child: PixelText(widget.message)),
                    ],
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
