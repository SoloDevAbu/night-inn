import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Adds the sound detector to the licenses screen.
final recordingLicensesProvider = Provider<void>((_) {
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString(
      'assets/models/yamnet/LICENSE.txt',
    );
    yield LicenseEntryWithLineBreaks(['YAMNet', 'LiteRT'], text);
  });
});
