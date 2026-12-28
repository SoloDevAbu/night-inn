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

class InnWidgetContent {
  const new({
    required this.title,
    required this.message,
    required this.imageLabel,
    this.imagePath,
  });

  final String title;
  final String message;

  /// Describes the picture to a screen reader.
  final String imageLabel;

  /// A PNG in the app's private storage.
  final String? imagePath;
}

@HostApi()
abstract class WidgetHostApi {
  @async
  WidgetUpdate update(InnWidgetContent content);

  @async
  bool canRequestPin();

  @async
  bool requestPin();
}
