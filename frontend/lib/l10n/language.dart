import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ar.dart';

/// The UI language: English or Arabic, remembered on this device. Material's own built-in labels stay
/// English because flutter_localizations would be a new dependency.
class LanguageManager extends ChangeNotifier {
  static const String _key = 'language';

  String _code = 'en';

  String get code => _code;

  bool get isArabic => _code == 'ar';

  TextDirection get direction => isArabic ? TextDirection.rtl : TextDirection.ltr;

  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _code = prefs.getString(_key) == 'ar' ? 'ar' : 'en';
    } catch (_) {
      _code = 'en';
    }
    notifyListeners();
  }

  Future<void> setLanguage(String code) async {
    _code = code == 'ar' ? 'ar' : 'en';
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key, _code);
    } catch (_) {
      // The choice still applies for this session.
    }
  }

  Future<void> toggle() => setLanguage(isArabic ? 'en' : 'ar');
}

final languageManager = LanguageManager();

/// The Arabic text for [english] when Arabic is on; English otherwise, and whenever no translation exists.
String tr(String english) => languageManager.isArabic ? (arabic[english] ?? english) : english;

/// [tr] with `{name}` placeholders filled after translation, e.g. trf('{n} days', {'n': 3}).
/// Numbers, money and dates passed in are isolated left-to-right (bidi rule).
String trf(String english, Map<String, Object?> args) {
  var text = tr(english);
  args.forEach((k, v) => text = text.replaceAll('{$k}', ltr('${v ?? ''}')));
  return text;
}

/// Keeps numbers, money and dates left-to-right inside Arabic text (Unicode isolate). A no-op in English.
String ltr(String value) => languageManager.isArabic && value.isNotEmpty ? '\u2066$value\u2069' : value;

/// Direction of user or AI text from its first strong letter, so Arabic reads right-to-left on an English page and English
/// reads left-to-right on an Arabic one. Null when there is no letter (numbers, links), so the page direction applies.
TextDirection? contentDirection(String text) {
  for (final r in text.runes) {
    if ((r >= 0x0590 && r <= 0x08FF) || (r >= 0xFB1D && r <= 0xFDFF) || (r >= 0xFE70 && r <= 0xFEFF)) return TextDirection.rtl;
    if ((r >= 0x41 && r <= 0x5A) || (r >= 0x61 && r <= 0x7A) || (r >= 0xC0 && r <= 0x24F)) return TextDirection.ltr;
  }
  return null;
}

/// User or AI text placed inside a longer line of page text. When its direction differs from the page's it is wrapped in
/// a first-strong isolate, so its punctuation stays at its own end; otherwise it is returned unchanged.
String isolated(String text) {
  final dir = contentDirection(text);
  final page = languageManager.isArabic ? TextDirection.rtl : TextDirection.ltr;
  return dir == null || dir == page ? text : '\u2068$text\u2069';
}
