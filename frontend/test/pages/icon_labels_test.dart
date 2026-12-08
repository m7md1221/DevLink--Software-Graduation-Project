import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A screen reader announces an icon-only button as just "button" unless it has a name.
void main() {
  // The argument list that opens at [open], parentheses balanced.
  String argsAt(String src, int open) {
    var depth = 0;
    for (var i = open; i < src.length; i++) {
      if (src[i] == '(') depth++;
      if (src[i] == ')' && --depth == 0) return src.substring(open, i + 1);
    }
    return '';
  }

  test('every icon-only button has an accessible name', () {
    final iconButton = RegExp(r'\bIconButton(?:\.(?!styleFrom)\w+)?\(');
    final tapTarget = RegExp(r'\b(?:GestureDetector|InkWell|InkResponse)\(');
    final unnamed = <String>[];
    for (final file in Directory('lib').listSync(recursive: true).whereType<File>()) {
      final path = file.path.replaceAll('\\', '/');
      if (!path.endsWith('.dart') || path.contains('/theme/')) continue;
      final src = file.readAsStringSync();
      String where(int at) => '$path:${'\n'.allMatches(src.substring(0, at)).length + 1}';
      String before(int at) => src.substring(at < 250 ? 0 : at - 250, at);

      for (final m in iconButton.allMatches(src)) {
        final args = argsAt(src, m.end - 1);
        if (!args.contains('tooltip:') && !RegExp(r'Semantics\(|Tooltip\(').hasMatch(before(m.start))) unnamed.add(where(m.start));
      }
      for (final m in tapTarget.allMatches(src)) {
        final args = argsAt(src, m.end - 1);
        final child = RegExp(r'child\s*:\s*(?:const\s+)?(\w+)\(').firstMatch(args)?.group(1);
        // Only targets that show an icon and nothing a screen reader could read.
        if (child == null || !{'Icon', 'Container', 'Padding', 'SizedBox', 'Center'}.contains(child)) continue;
        if (!args.contains('Icon(') || RegExp(r'\bText\(|\btrf?\(|Image|Avatar|semanticLabel|Semantics').hasMatch(args)) continue;
        if (!RegExp(r'Semantics\(|Tooltip\(').hasMatch(before(m.start))) unnamed.add(where(m.start));
      }
    }
    expect(unnamed, isEmpty, reason: 'give these a tooltip or wrap them in Semantics(button: true, label: ...)');
  });
}
