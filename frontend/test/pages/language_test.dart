import 'package:devlink/l10n/ar.dart';
import 'package:devlink/l10n/language.dart';
import 'package:devlink/widgets/dl/dl_widgets.dart';
import 'package:devlink/widgets/theme_toggle.dart';
import 'package:flutter/material.dart';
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

  testWidgets('the switch is labelled in the language it switches to and remembers the choice', (tester) async {
    await languageManager.load();
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: Center(child: LanguageToggle()))));
    expect(find.text('العربية'), findsOneWidget);

    await tester.tap(find.byType(LanguageToggle));
    await tester.pump();
    expect(languageManager.isArabic, isTrue);
    expect((await SharedPreferences.getInstance()).getString('language'), 'ar');
  });
}
