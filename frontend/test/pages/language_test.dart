import 'dart:io';

import 'package:devlink/l10n/ar.dart';
import 'package:devlink/l10n/language.dart';
import 'package:devlink/widgets/dl/dl_widgets.dart';
import 'package:devlink/theme/theme_manager.dart';
import 'package:devlink/widgets/theme_toggle.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() => languageManager.setLanguage('en'));

  test('English is the default and untranslated text falls back to English', () async {
    await languageManager.load();
    expect(languageManager.isArabic, isFalse);
    expect(tr('Sign in'), 'Sign in');

    await languageManager.setLanguage('ar');
    expect(tr('Sign in'), 'تسجيل الدخول');
    expect(tr('A sentence nobody translated'), 'A sentence nobody translated');
    expect(languageManager.direction, TextDirection.rtl);
  });

  test('numbers, money and dates stay left-to-right inside Arabic text', () async {
    await languageManager.setLanguage('ar');
    expect(formatBudget(300, 500), '\u2066\$300\u2060–\u2060500\u2069');
    expect(formatDeadline(14), '\u206614\u2069 يومًا');
    expect(trf('{a} of {b}', {'a': 2, 'b': 3}), '\u20662\u2069 من \u20663\u2069');

    await languageManager.setLanguage('en');
    expect(formatBudget(300, 500), '\$300\u2060–\u2060500');
    expect(formatDeadline(14), '14 days');
  });

  test('user text inside a line of page text is isolated only when its direction differs', () async {
    await languageManager.setLanguage('ar');
    expect(isolated('Fix the login.'), '\u2068Fix the login.\u2069');
    expect(isolated('إصلاح الدخول.'), 'إصلاح الدخول.');
    expect(isolated('42'), '42');

    await languageManager.setLanguage('en');
    expect(isolated('Fix the login.'), 'Fix the login.');
    expect(isolated('إصلاح الدخول.'), '\u2068إصلاح الدخول.\u2069');
  });

  test('every Arabic entry keeps the placeholders of its English key', () {
    final placeholder = RegExp(r'\{[a-z]+\}');
    arabic.forEach((en, ar) {
      final want = placeholder.allMatches(en).map((m) => m[0]).toSet();
      final got = placeholder.allMatches(ar).map((m) => m[0]).toSet();
      expect(got, want, reason: en);
      expect(ar.trim(), isNotEmpty, reason: en);
    });
  });

  test('every literal tr()/trf() key in the app has an Arabic entry', () {
    // Names, addresses and file types that read the same in both languages.
    const same = {'DevLink', 'Hala Codes', 'PDF', 'admin@example.com', 'user@example.com', 'you@example.com'};
    const single = r"'(?:[^'\\]|\\.)*'";
    const double = r'"(?:[^"\\]|\\.)*"';
    final literal = RegExp('$single|$double');
    final call = RegExp(r'\btrf?\(\s*((?:(?:' '$single|$double' r')\s*)+)[,)]');
    String unquote(String l) => l.substring(1, l.length - 1).replaceAll(r"\'", "'").replaceAll(r'\"', '"').replaceAll(r'\n', '\n');
    final missing = <String>{};
    for (final file in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart') || file.path.contains('l10n')) continue;
      for (final m in call.allMatches(file.readAsStringSync())) {
        final key = literal.allMatches(m[1]!).map((l) => unquote(l[0]!)).join();
        if (key.contains(r'$') || same.contains(key)) continue;
        if (!arabic.containsKey(key)) missing.add('${file.path}: $key');
      }
    }
    expect(missing, isEmpty);
  });

  test('no hard-coded English in places the user reads', () {
    const quoted = r"""('(?:[^'\\\n]|\\.)*'|"(?:[^"\\\n]|\\.)*")""";
    // A literal handed straight to a widget, a label or a toast, without tr().
    final uiSlot = RegExp(r'(?<!pw\.)(?:\bText\(|\b(?:labelText|hintText|helperText|errorText|tooltip|semanticLabel|semanticsLabel|label|title|subtitle|message|actionLabel)\s*:|CustomToast\.show\(\s*context\s*,)\s*' + quoted);
    // A validator's answer is shown under the field.
    final validatorReturn = RegExp(r'\breturn\s*' + quoted);
    // A fallback sentence: translated where it is shown (tr(x ?? 'A') or ApiResult.message), so it needs an entry.
    final fallback = RegExp(r'(?:\?\?|\bmessage\s*:)\s*' + quoted);
    final prose = RegExp(r"^[A-Z][a-z]+(?:[ ,.'’?!:…-]|$)");
    // The language switch names English in English, and the admin PDF export is English only (no Arabic font in it).
    const allowed = {'English', 'DevLink', 'PDF', 'Hala Codes'};
    String unquote(String l) => l.substring(1, l.length - 1).replaceAll(r"\'", "'").replaceAll(r'\"', '"');

    final hardCoded = <String>{};
    final untranslated = <String>{};
    for (final file in Directory('lib').listSync(recursive: true).whereType<File>()) {
      final path = file.path.replaceAll('\\', '/');
      if (!path.endsWith('.dart') || path.contains('/l10n/') || path.contains('/data/')) continue;
      final src = file.readAsStringSync();
      final ui = path.contains('/pages/') || path.contains('/widgets/');
      if (ui) {
        for (final m in uiSlot.allMatches(src)) {
          final s = unquote(m[1]!);
          if (prose.hasMatch(s) && !allowed.contains(s)) hardCoded.add('$path: $s');
        }
        for (final m in validatorReturn.allMatches(src)) {
          final s = unquote(m[1]!);
          final before = src.substring(m.start < 400 ? 0 : m.start - 400, m.start);
          if (prose.hasMatch(s) && before.contains('validator:')) hardCoded.add('$path (validator): $s');
        }
      }
      for (final m in fallback.allMatches(src)) {
        final s = unquote(m[1]!);
        if (!prose.hasMatch(s) || s.contains(r'$') || allowed.contains(s) || arabic.containsKey(s)) continue;
        // In pages only fallbacks that are shown count; data defaults ('Pending', 'Customer' as a type) are compared, not shown.
        final line = src.substring(src.lastIndexOf('\n', m.start) + 1, m.start);
        if (ui && !RegExp(r'\btrf?\(').hasMatch(line)) continue;
        untranslated.add('$path: $s');
      }
    }
    expect(hardCoded, isEmpty, reason: 'wrap these in tr()');
    expect(untranslated, isEmpty, reason: 'add these to lib/l10n/ar.dart');
  });

  testWidgets("Material's own labels follow the app language", (tester) async {
    await languageManager.setLanguage('ar');
    late BuildContext captured;
    await tester.pumpWidget(MaterialApp(
      locale: Locale(languageManager.code),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Builder(builder: (context) {
        captured = context;
        return const SizedBox();
      }),
    ));
    expect(MaterialLocalizations.of(captured).cancelButtonLabel, 'الإلغاء');
    expect(Directionality.of(captured), TextDirection.rtl);
  });

  testWidgets('the settings card switches language and theme and shows the current choice', (tester) async {
    await languageManager.load();
    final theme = ThemeManager();
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: DLSettingsCard(themeManager: theme))));
    expect(find.text('Settings'), findsOneWidget);

    await tester.tap(find.text('العربية'));
    await tester.pump();
    expect(languageManager.isArabic, isTrue);

    await tester.tap(find.text('Dark'));
    await tester.pump();
    expect(theme.isDark, isTrue);
  });

  testWidgets('the switch is labelled in the language it switches to and remembers the choice', (tester) async {
    await languageManager.load();
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: Center(child: LanguageToggle()))));
    expect(find.text('العربية'), findsOneWidget);

    await tester.tap(find.byType(LanguageToggle));
    await tester.pump();
    expect(languageManager.isArabic, isTrue);
    expect((await SharedPreferences.getInstance()).getString('language'), 'ar');
  });

  test('content direction follows the first letter, not the page language', () {
    expect(contentDirection('يستطيع الزبون الحجز من هاتفه.'), TextDirection.rtl);
    expect(contentDirection('  300\$ – يستطيع'), TextDirection.rtl);
    expect(contentDirection('A customer can book from a phone.'), TextDirection.ltr);
    expect(contentDirection('https://x.example.test/menu'), TextDirection.ltr);
    expect(contentDirection('300 – 550'), isNull);
  });

  test('text people wrote keeps its own direction wherever it is shown', () {
    // Fields that hold what a customer, programmer, admin or the AI wrote. Server answers (result.message) and
    // notifications are translated by the server, so they are not listed.
    final userField = RegExp(r"(post|msg|app|p|c)\.(title|content|proposal|subject|message)\b"
        r"|\['(projectTitle|title|text|note|comment|oldText|summary|body)'\]");
    final missing = <String>[];
    for (final file in Directory('lib').listSync(recursive: true).whereType<File>()) {
      if (!file.path.endsWith('.dart')) continue;
      final src = file.readAsStringSync();
      for (final m in RegExp(r'\bText\(').allMatches(src)) {
        var depth = 1, i = m.end;
        while (i < src.length && depth > 0) {
          final c = src[i++];
          if (c == '(') depth++;
          if (c == ')') depth--;
        }
        final call = src.substring(m.end, i - 1);
        final firstArg = call.split(RegExp(r',\s*\w+:')).first;
        if (!userField.hasMatch(firstArg) || firstArg.contains('tr(') || firstArg.contains('trf(')) continue;
        if (call.contains('textDirection:') || firstArg.contains('isolated(')) continue;
        missing.add('${file.path}:${src.substring(0, m.start).split('\n').length}');
      }
    }
    expect(missing, isEmpty, reason: 'add textDirection: contentDirection(...) or wrap the text in isolated(...)');
  });
}
