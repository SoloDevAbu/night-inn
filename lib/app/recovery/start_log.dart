import 'dart:io';

/// Remembers how the last starts went, in files of its own. The settings and
/// the database cannot hold it, because they may be what is broken.
///
/// Only [wantNewSettings] ever throws. A phone that is out of space or refuses
/// to write must still be able to start the app.
final class StartLog {
  const new(this._root);

  /// So many starts in a row that broke off mean that the next one will too.
  static const tooMany = 3;

  final Directory _root;

  File get _starts => File('${_root.path}/night_inn.starts');

  /// The user wants new settings, and that is not finished yet.
  File get _newSettings => File('${_root.path}/night_inn.new_settings');
  File get _suspect => File('${_root.path}/night_inn.suspect');

  /// Notes that the app is starting, and returns how many starts in a row
  /// broke off before this one.
  int begin() {
    final before = _count;
    _attempt(() => _starts.writeAsStringSync('${before + 1}', flush: true));
    return before;
  }

  int get _count {
    try {
      return int.tryParse(_starts.readAsStringSync()) ?? 0;
    } on FileSystemException {
      return 0;
    }
  }

  /// The start ended on the recovery screen, so it did not break off.
  void stopped() {
    final count = _count;
    if (count <= 1) return holds();
    _attempt(() => _starts.writeAsStringSync('${count - 1}', flush: true));
  }

  /// The app runs, or the user left it. A crash does neither.
  void holds() => _attempt(() {
    if (_starts.existsSync()) _starts.deleteSync();
  });

  /// Whether something hinted that the database is damaged.
  bool get isSuspect => _suspect.existsSync();

  /// Has the next start look at the whole database.
  void suspect() => _attempt(_suspect.createSync);

  void trust() => _attempt(() {
    if (_suspect.existsSync()) _suspect.deleteSync();
  });

  bool get wantsNewSettings => _newSettings.existsSync();

  /// Unlike the rest this throws, because nothing may be deleted without it.
  void wantNewSettings() => _newSettings.createSync();

  void hasNewSettings() => _attempt(() {
    if (_newSettings.existsSync()) _newSettings.deleteSync();
  });

  static void _attempt(void Function() change) {
    try {
      change();
    } on FileSystemException {
      // See above.
    }
  }
}
