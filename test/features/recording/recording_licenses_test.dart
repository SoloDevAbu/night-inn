import 'package:flutter_test/flutter_test.dart';
import 'package:night_inn/features/recording/recording.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('lists the detector and every library inside it', () async {
    final texts = {
      await for (final license in loadRecordingLicenses())
        license.packages.single: license.paragraphs
            .map((paragraph) => paragraph.text)
            .join('\n'),
    };
    expect(texts.keys.take(3), ['YAMNet', 'LiteRT', 'LiteRT: Slinky']);
    expect(texts, hasLength(139));
    expect(texts['YAMNet'], contains('Apache License'));
    expect(texts['LiteRT'], contains('Apache License'));
    expect(texts['LiteRT: XNNPACK'], contains('Redistribution'));
    expect(texts.values, everyElement(hasLength(greaterThan(100))));
  });
}
