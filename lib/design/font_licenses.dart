import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Adds the pixel fonts to Flutter's license list. Call once at startup.
void registerFontLicenses({AssetBundle? bundle}) {
  LicenseRegistry.addLicense(() async* {
    for (final (name, file) in const [
      ('Jersey 10', 'OFL-Jersey10.txt'),
      ('VT323', 'OFL-VT323.txt'),
    ]) {
      final text = await (bundle ?? rootBundle).loadString(
        'assets/fonts/$file',
      );
      yield LicenseEntryWithLineBreaks([name], text);
    }
  });
}
