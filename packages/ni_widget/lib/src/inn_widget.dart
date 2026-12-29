import 'package:flutter/foundation.dart';
import 'package:ni_widget/src/messages.g.dart';

/// What the widget shows from a moment on.
@immutable
class InnWidgetEntry {
  const new({required this.from, required this.content});

  final DateTime from;
  final InnWidgetContent content;
}

/// The live inn on the home screen.
abstract interface class InnWidget {
  /// Replaces what every placed widget shows, now and later, for example the
  /// inn at night and then in the morning. The app need not run for the change.
  /// [entries] go from early to late, and the first one shows at once. They are
  /// kept over a restart of the phone, together with the [pictures] that they
  /// name.
  Future<WidgetUpdate> update(
    List<InnWidgetEntry> entries, {
    Map<String, InnWidgetPicture> pictures = const {},
  });

  /// Whether the launcher lets apps offer a widget.
  Future<bool> canRequestPin();

  /// Offers to place the widget. Returns false if the launcher refuses to ask.
  /// The user's answer is not reported.
  Future<bool> requestPin();
}

/// Refuses entries that leave open what to show.
void checkEntries(
  List<InnWidgetEntry> entries,
  Map<String, InnWidgetPicture> pictures,
) {
  if (entries.isEmpty) {
    throw ArgumentError.value(entries, 'entries', 'Needs an entry');
  }
  for (var i = 1; i < entries.length; i++) {
    if (!entries[i - 1].from.isBefore(entries[i].from)) {
      throw ArgumentError.value(entries, 'entries', 'Must go early to late');
    }
  }
  for (final InnWidgetEntry(:content) in entries) {
    if (content.picture case final name? when !pictures.containsKey(name)) {
      throw ArgumentError.value(name, 'pictures', 'Is missing');
    }
  }
}
