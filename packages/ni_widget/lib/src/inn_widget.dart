import 'package:ni_widget/src/messages.g.dart';

/// The live inn on the home screen.
abstract interface class InnWidget {
  /// Shows new content on every placed widget. It is kept, so the widget looks
  /// the same after a restart.
  Future<WidgetUpdate> update(InnWidgetContent content);

  /// Whether the launcher lets apps offer a widget.
  Future<bool> canRequestPin();

  /// Offers to place the widget. Returns false if the launcher refuses to ask.
  /// The user's answer is not reported.
  Future<bool> requestPin();
}
