import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Printed API answers once put users' emails, phones and an access token in the browser console.
void main() {
  test('the app prints nothing to the console', () {
    final call = RegExp(r'(^|[^\w.])(print|debugPrint|debugPrintSynchronously)\s*\(|developer\.log\s*\(|\bstd(out|err)\.write');
    final found = <String>[];
    for (final file in Directory('lib').listSync(recursive: true).whereType<File>().where((f) => f.path.endsWith('.dart'))) {
      final lines = file.readAsLinesSync();
      for (var i = 0; i < lines.length; i++) {
        if (!lines[i].trimLeft().startsWith('//') && call.hasMatch(lines[i])) found.add('${file.path}:${i + 1}');
      }
    }
    expect(found, isEmpty, reason: 'Show the person a message instead of printing.');
  });
}
