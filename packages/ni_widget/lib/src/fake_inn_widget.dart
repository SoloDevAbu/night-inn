import 'package:ni_widget/src/inn_widget.dart';
import 'package:ni_widget/src/messages.g.dart';

/// A widget that only remembers its [content].
class FakeInnWidget implements InnWidget {
  new({required this.now});

  final DateTime Function() now;

  /// Set to false to play a phone without widgets.
  bool isSupported = true;

  /// Whether the launcher lets apps offer a widget.
  bool canPin = true;

  /// Whether the user has a widget on the home screen.
  bool isPlaced = false;

  /// What the user answers when the widget is offered.
  bool acceptsPin = true;

  List<InnWidgetEntry> _entries = const [];
  Map<String, InnWidgetPicture> _pictures = const {};

  /// How often the app sent something.
  int updates = 0;

  /// What the widget shows now and later.
  List<InnWidgetEntry> get entries => _entries;

  /// What the widget shows now.
  InnWidgetContent? get content =>
      (_entries.where((entry) => !entry.from.isAfter(now())).lastOrNull ??
              _entries.firstOrNull)
          ?.content;

  /// The picture that the widget shows now.
  InnWidgetPicture? get picture => _pictures[content?.picture];

  @override
  Future<WidgetUpdate> update(
    List<InnWidgetEntry> entries, {
    Map<String, InnWidgetPicture> pictures = const {},
  }) async {
    checkEntries(entries, pictures);
    updates++;
    if (!isSupported) return WidgetUpdate.unsupported;
    _entries = List.of(entries);
    _pictures = Map.of(pictures);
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
