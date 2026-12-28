import 'package:ni_widget/src/inn_widget.dart';
import 'package:ni_widget/src/messages.g.dart';

/// The phone's own widget.
class NativeInnWidget implements InnWidget {
  new([WidgetHostApi? host]) : _host = host ?? WidgetHostApi();

  final WidgetHostApi _host;

  @override
  Future<WidgetUpdate> update(List<InnWidgetEntry> entries) async {
    checkEntries(entries);
    return await _host.update([
      for (final entry in entries)
        EntryMessage(
          fromMs: entry.from.millisecondsSinceEpoch,
          content: entry.content,
        ),
    ]);
  }

  @override
  Future<bool> canRequestPin() => _host.canRequestPin();

  @override
  Future<bool> requestPin() => _host.requestPin();
}
