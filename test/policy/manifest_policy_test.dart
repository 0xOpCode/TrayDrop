import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('AndroidManifest disables backup', () {
    final manifestFile = File('android/app/src/main/AndroidManifest.xml');
    expect(manifestFile.existsSync(), isTrue);
    final contents = manifestFile.readAsStringSync();
    expect(contents, contains('android:allowBackup="false"'));
  });
}
