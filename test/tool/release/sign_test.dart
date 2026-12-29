import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The release workflow tries out signing itself whenever it changes. This
/// checks that a mistake with the key stops the release, instead of falling
/// back to a test key.
void main() {
  late Directory folder;

  setUp(() {
    folder = Directory.systemTemp.createTempSync('sign');
    addTearDown(() => folder.deleteSync(recursive: true));
  });

  String keystore({required String alias}) {
    final path = '${folder.path}/$alias.p12';
    final result = Process.runSync('keytool', [
      '-genkeypair',
      ...['-keystore', path, '-storetype', 'PKCS12', '-alias', alias],
      ...['-storepass', 'password', '-keyalg', 'RSA', '-dname', 'CN=Test'],
    ]);
    expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');
    return base64.encode(File(path).readAsBytesSync());
  }

  void expectFailure(String? keystore, String? password, String reason) {
    final result = Process.runSync(
      'tool/release/sign.sh',
      ['app.aab', 'app.apk', '${folder.path}/out', 'night-inn'],
      environment: {
        'UPLOAD_KEYSTORE_BASE64': ?keystore,
        'UPLOAD_KEYSTORE_PASSWORD': ?password,
      },
    );
    expect(result.exitCode, 1);
    expect(result.stderr, contains('FAILED: $reason'));
    expect(Directory('${folder.path}/out').existsSync(), isFalse);
  }

  test('fails when half of the key is missing', () {
    expectFailure('abc', null, 'UPLOAD_KEYSTORE_BASE64 is set, but');
    expectFailure(null, 'abc', 'UPLOAD_KEYSTORE_PASSWORD is set, but');
  });

  test('fails when the keystore is not base64', () {
    expectFailure('!!!', 'password', 'UPLOAD_KEYSTORE_BASE64 is not a file');
  });

  test('fails when the password is wrong', () {
    expectFailure(keystore(alias: 'upload'), 'wrong', 'the keystore does not');
  });

  test('fails when the key has another name', () {
    expectFailure(keystore(alias: 'other'), 'password', 'the keystore has no');
  });
}
