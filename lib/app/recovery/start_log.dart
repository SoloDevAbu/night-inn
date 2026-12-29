import 'dart:io';

/// Remembers how the last starts went, in files of its own. The settings and
/// the database cannot hold it, because they may be what is broken.
///
/// Nothing in here ever throws. A phone that is out of space or refuses to
/// write must still be able to start the app.
final class StartLog {
  const new(this._root);

  /// So many starts in a row that broke off mean that the next one will too.
  static const tooMany = 3;

  final Directory _root;

  File get _starts => File('${_root.path}/night_inn.starts');
  File get _suspect => File('${_root.path}/night_inn.suspect');

  /// Notes that the app is starting, and returns how many starts in a row
  /// broke off before this one.
  int begin() {
    var before = 0;
    try {
      before = int.tryParse(_starts.readAsStringSync()) ?? 0;
    } on FileSystemException {
      // None did.
    }
    _attempt(() => _starts.writeAsStringSync('${before + 1}', flush: true));
    return before;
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

  static void _attempt(void Function() change) {
    try {
      change();
    } on FileSystemException {
      // See above.
    }
  }
}
