import 'package:ni_widget/src/inn_widget.dart';
import 'package:ni_widget/src/messages.g.dart';

/// A widget that only remembers its [content].
class FakeInnWidget implements InnWidget {
  /// Set to false to play a phone without widgets.
  bool isSupported = true;

  /// Whether the launcher lets apps offer a widget.
  bool canPin = true;

  /// Whether the user has a widget on the home screen.
  bool isPlaced = false;

  /// What the user answers when the widget is offered.
  bool acceptsPin = true;

  InnWidgetContent? _content;

  InnWidgetContent? get content => _content;

  @override
  Future<WidgetUpdate> update(InnWidgetContent content) async {
    if (!isSupported) return WidgetUpdate.unsupported;
    _content = content;
    return isPlaced ? WidgetUpdate.updated : WidgetUpdate.notPlaced;
  }

  @override
  Future<bool> canRequestPin() async => isSupported && canPin;

  @override
  Future<bool> requestPin() async {
    if (!await canRequestPin()) return false;
    if (acceptsPin) isPlaced = true;
    return true;
  }
}
