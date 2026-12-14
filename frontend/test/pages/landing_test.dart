import 'package:devlink/l10n/language.dart';
import 'package:devlink/pages/Common/landing/landing_hero.dart';
import 'package:devlink/pages/Common/landing/landing_sections.dart';
import 'package:devlink/pages/Common/welcome_page.dart';
import 'package:devlink/services/public_service.dart';
import 'package:devlink/theme/app_theme.dart';
import 'package:devlink/theme/motion.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _app(Widget child, {bool reduce = false, bool arabic = false}) =>
    MaterialApp(
      theme: AppTheme.lightTheme,
      locale: Locale(arabic ? 'ar' : 'en'),
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: MediaQuery(
        data: const MediaQueryData(
                size: Size(1280, 900), disableAnimations: false)
            .copyWith(disableAnimations: reduce),
        child: Scaffold(body: SingleChildScrollView(child: child)),
      ),
    );

/// Moves time on in 16 ms frames, as a real screen would, so the card's
/// waits and its short animations can follow each other.
Future<void> _advance(WidgetTester tester, int ms) async {
  for (var t = 0; t < ms; t += 16) {
    await tester.pump(const Duration(milliseconds: 16));
  }
}

int _checks() => find.byIcon(Icons.check_circle_rounded).evaluate().length;

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    DLMotion.forceReduced = false; // these tests are about the motion itself
  });
  tearDown(() async {
    DLMotion.forceReduced = true;
    await languageManager.setLanguage('en');
  });

  testWidgets('the hero card accepts requirements one by one, then starts over',
      (tester) async {
    await tester
        .pumpWidget(_app(const SizedBox(width: 420, child: LiveProjectCard())));
    await tester.pump();
    expect(_checks(), 0); // loop start: nothing accepted yet
    await _advance(tester, 2500); // past the first tick (0.24 of 9 s)
    expect(_checks(), 1);
    await _advance(tester, 2200); // past all three ticks
    expect(_checks(), 3);
    expect(find.text('3/4 accepted'), findsOneWidget);
    await _advance(tester, 4400); // the loop restarts
    expect(_checks(), 0);
    await tester.pumpWidget(const SizedBox()); // stop the loop
  });

  testWidgets(
      'reduced motion: the hero card shows the finished state and never moves',
      (tester) async {
    await tester.pumpWidget(_app(
        const SizedBox(width: 420, child: LiveProjectCard()),
        reduce: true));
    expect(_checks(), 3);
    expect(find.text('3/4 accepted'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    expect(_checks(), 3);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets(
      'stats are hidden when the server cannot be reached, never shown as zeros',
      (tester) async {
    await tester.pumpWidget(_app(LandingStats(load: () async => null)));
    await tester.pumpAndSettle();
    expect(find.text('projects posted'), findsNothing);
  });

  testWidgets('stats show the live numbers', (tester) async {
    await tester.pumpWidget(_app(
        LandingStats(
            load: () async => const PublicStats(
                projects: 23,
                requirementsAccepted: 41,
                programmers: 9,
                completedEngagements: 2)),
        reduce: true));
    await tester.pumpAndSettle();
    expect(find.text('23'), findsOneWidget);
    expect(find.text('41'), findsOneWidget);
  });

  testWidgets(
      'the Scope Coach teaser shows labelled example requirements and a way to the real coach',
      (tester) async {
    var started = 0;
    await tester.pumpWidget(
        _app(LandingScopeTeaser(onStart: () => started++), reduce: true));
    await tester.enterText(find.byType(TextField), 'QR menu for my cafe');
    await tester.tap(find.text('Suggest requirements'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Example suggestions'), findsOneWidget);
    expect(find.textContaining('QR code opens the menu'), findsOneWidget);
    // Under the examples, a clear way to the real coach.
    await tester.ensureVisible(find.text('Sign up to try the real AI coach'));
    await tester.tap(find.text('Sign up to try the real AI coach'));
    expect(started, 1);
  });

  for (final width in [390.0, 1280.0]) {
    testWidgets(
        'the welcome page lays out in Arabic at $width px with no overflow',
        (tester) async {
      DLMotion.forceReduced = true;
      await languageManager.setLanguage('ar');
      tester.view.physicalSize = Size(width, 2400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      // Collect full reports (they name the widget that overflowed) instead of only the first message.
      final reports = <String>[];
      final previous = FlutterError.onError;
      FlutterError.onError = (details) =>
          reports.add(details.toString().split('\n').take(14).join('\n'));
      await tester.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        locale: const Locale('ar'),
        supportedLocales: const [Locale('en'), Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const WelcomePage(),
      ));
      await tester.pumpAndSettle();
      expect(find.text('ابدأ الآن'), findsWidgets);
      // Scroll to the end: every section builds in Arabic.
      await tester.drag(
          find.byType(SingleChildScrollView).first, const Offset(0, -20000));
      await tester.pumpAndSettle();
      FlutterError.onError = previous;
      expect(reports, isEmpty, reason: reports.join('\n----\n'));
    });
  }
}
