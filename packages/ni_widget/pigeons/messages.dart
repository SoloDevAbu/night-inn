import 'package:pigeon/pigeon.dart';

@ConfigurePigeon(
  PigeonOptions(
    dartOut: 'lib/src/messages.g.dart',
    dartPackageName: 'ni_widget',
    kotlinOut: 'android/src/main/kotlin/com/solodevabu/ni_widget/Messages.g.kt',
    kotlinOptions: KotlinOptions(package: 'com.solodevabu.ni_widget'),
  ),
)
enum WidgetUpdate {
  updated,

  /// No widget is on the home screen. The content is kept for the first one.
  notPlaced,

  /// This phone or build has no widget.
  unsupported,
}

/// What the widget shows for a while.
class InnWidgetContent {
  const new({
    required this.title,
    required this.message,
    required this.label,
    this.picture,
  });

  final String title;
  final String message;

  /// What a screen reader says for the whole widget.
  final String label;

  /// The name of a picture that is sent along. Without one, the widget shows
  /// the inn that comes with the app.
  final String? picture;
}

/// Pixel art, with one pixel for each art pixel. The widget enlarges it without
/// blur and cuts off what does not fit.
class InnWidgetPicture {
  const new({
    required this.png,
    required this.focusLeft,
    required this.focusTop,
    required this.focusWidth,
    required this.focusHeight,
  });

  final Uint8List png;

  // The part to show even on a small widget, in pixels of the picture.
  final int focusLeft;
  final int focusTop;
  final int focusWidth;
  final int focusHeight;
}

class EntryMessage {
  const new({required this.fromMs, required this.content});

  final int fromMs;
  final InnWidgetContent content;
}

@HostApi()
abstract class WidgetHostApi {
  @async
  WidgetUpdate update(
    List<EntryMessage> entries,
    Map<String, InnWidgetPicture> pictures,
  );

  @async
  bool canRequestPin();

  @async
  bool requestPin();
}
