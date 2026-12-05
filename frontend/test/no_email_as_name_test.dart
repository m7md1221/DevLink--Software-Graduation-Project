import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Guards the sign-in paths: the home pages get the profile name, never the email (fixed 2026-12-05).
void main() {
  test('no page passes the email as the name shown on the home pages', () {
    final offenders = <String>[];
    for (final f in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      final text = f.readAsStringSync();
      if (RegExp(r'authorName:\s*email\b').hasMatch(text) || RegExp(r'authorName:\s*\w*\.?email\b', caseSensitive: false).hasMatch(text)) {
        offenders.add(f.path);
      }
    }
    expect(offenders, isEmpty);
  });
}
