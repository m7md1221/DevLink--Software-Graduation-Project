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
}
