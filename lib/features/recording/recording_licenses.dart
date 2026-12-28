import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Adds the sound detector to the licenses screen.
final recordingLicensesProvider = Provider<void>(
  (_) => LicenseRegistry.addLicense(loadRecordingLicenses),
);

@visibleForTesting
Stream<LicenseEntry> loadRecordingLicenses() async* {
  const folder = 'assets/models/yamnet';
  yield LicenseEntryWithLineBreaks(const [
    'YAMNet',
  ], await rootBundle.loadString('$folder/LICENSE.txt'));
  final notices = await rootBundle.load('$folder/LITERT_NOTICES.txt.gz');
  for (final (name, text) in _unpack(Uint8List.sublistView(notices))) {
    yield LicenseEntryWithLineBreaks([name], text);
  }
}

/// LiteRT's own license, then those of the libraries inside it. Each starts
/// with a name and a colon after two empty lines.
List<(String, String)> _unpack(Uint8List notices) {
  final text = '\n\n\n${utf8.decode(gzip.decode(notices))}';
  final headings = RegExp(r'\n\n\n([^\n:]{1,60}):\n\n')
      .allMatches(text)
      .toList();
  return [
    for (final (index, heading) in headings.indexed)
      (
        index == 0 ? heading.group(1)! : 'LiteRT: ${heading.group(1)}',
        text.substring(
          heading.end,
          index + 1 < headings.length ? headings[index + 1].start : null,
        ),
      ),
  ];
}
