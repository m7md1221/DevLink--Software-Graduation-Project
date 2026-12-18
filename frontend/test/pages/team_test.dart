import 'package:devlink/content/team.dart';
import 'package:devlink/l10n/language.dart';
import 'package:devlink/pages/Common/about_page.dart';
import 'package:devlink/pages/Common/landing/landing_team.dart';
import 'package:devlink/theme/app_theme.dart';
import 'package:devlink/theme/motion.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/link.dart';

Future<void> _pump(WidgetTester tester, Widget child,
    {double width = 1280, bool arabic = false, bool dark = false}) async {
  tester.view.physicalSize = Size(width, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await languageManager.setLanguage(arabic ? 'ar' : 'en');
  await tester.pumpWidget(MaterialApp(
    theme: dark ? AppTheme.darkTheme : AppTheme.lightTheme,
    locale: Locale(arabic ? 'ar' : 'en'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: Directionality(
      textDirection: languageManager.direction,
      child: Scaffold(body: SingleChildScrollView(child: child)),
    ),
  ));
  await tester.pumpAndSettle();
}

double _photoScale(WidgetTester tester, int i) => tester.widget<AnimatedScale>(find.byType(AnimatedScale).at(i)).scale;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(() async {
    DLMotion.forceReduced = true;
    await languageManager.setLanguage('en');
  });

  testWidgets('the team section shows both people, their LinkedIn links and the supervisor', (tester) async {
    await _pump(tester, const LandingTeam());
    expect(find.text('THE TEAM'), findsOneWidget);
    expect(find.text('Mohammad Dawabsheh'), findsOneWidget);
    expect(find.text('Eyas Abu Saeed'), findsOneWidget);
    expect(find.text('Computer Engineering, An-Najah National University'), findsNWidgets(2));
    expect(find.text('Supervised by Dr. Muhannad Al-Jabi'), findsOneWidget);
    // Real links that open a new tab, each with a label that names the person.
    final links = tester.widgetList<Link>(find.byType(Link)).toList();
    expect(links.map((l) => l.uri.toString()), teamMembers.map((m) => m.linkedIn));
    expect(links.every((l) => l.target == LinkTarget.blank), isTrue);
    expect(find.bySemanticsLabel('Mohammad Dawabsheh on LinkedIn'), findsOneWidget);
    expect(find.bySemanticsLabel('Eyas Abu Saeed on LinkedIn'), findsOneWidget);
    expect(find.bySemanticsLabel('Photo of Eyas Abu Saeed'), findsOneWidget);
  });

  testWidgets('photos keep a fixed size, so nothing moves when they load', (tester) async {
    await _pump(tester, const LandingTeam());
    expect(find.byType(TeamPhoto), findsNWidgets(2));
    for (var i = 0; i < 2; i++) {
      expect(tester.getSize(find.byType(TeamPhoto).at(i)), const Size(TeamPhoto.size + 10, TeamPhoto.size + 10));
    }
  });

  testWidgets('cards sit side by side on wide screens and stack on phones', (tester) async {
    await _pump(tester, const LandingTeam(), width: 1280);
    final a = tester.getTopLeft(find.text('Mohammad Dawabsheh'));
    final b = tester.getTopLeft(find.text('Eyas Abu Saeed'));
    expect((a.dy - b.dy).abs(), lessThan(1));
    expect(tester.getSize(find.byType(TeamCard).first).width, tester.getSize(find.byType(TeamCard).last).width);

    await _pump(tester, const LandingTeam(), width: 360);
    expect(tester.getTopLeft(find.text('Eyas Abu Saeed')).dy,
        greaterThan(tester.getTopLeft(find.text('Mohammad Dawabsheh')).dy + 100));
    expect(tester.takeException(), isNull);
  });

  testWidgets('Arabic: names, lines and labels read in Arabic, right to left, in dark mode too', (tester) async {
    await _pump(tester, const LandingTeam(), arabic: true, dark: true, width: 768);
    expect(find.text('محمد دوابشة'), findsOneWidget);
    expect(find.text('إياس أبو سعيد'), findsOneWidget);
    expect(find.text('بإشراف د. مهند الجابي'), findsOneWidget);
    expect(find.bySemanticsLabel('محمد دوابشة على LinkedIn'), findsOneWidget);
    // Right to left: the first person is on the right.
    expect(tester.getCenter(find.text('محمد دوابشة')).dx, greaterThan(tester.getCenter(find.text('إياس أبو سعيد')).dx));
    expect(tester.takeException(), isNull);
  });

  testWidgets('hovering a card grows its photo slightly; reduced motion keeps it still', (tester) async {
    DLMotion.forceReduced = false;
    await _pump(tester, const LandingTeam());
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    addTearDown(mouse.removePointer);
    await mouse.addPointer(location: Offset.zero);
    await mouse.moveTo(tester.getCenter(find.text('Mohammad Dawabsheh')));
    await tester.pumpAndSettle();
    expect(_photoScale(tester, 0), 1.03);
    expect(_photoScale(tester, 1), 1);

    DLMotion.forceReduced = true;
    await _pump(tester, const LandingTeam());
    await mouse.moveTo(tester.getCenter(find.text('Eyas Abu Saeed')));
    await tester.pumpAndSettle();
    expect(_photoScale(tester, 1), 1);
  });

  testWidgets('the About page explains the idea and the goals, then shows the team', (tester) async {
    tester.view.physicalSize = const Size(1280, 3000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.lightTheme, home: const AboutPage()));
    await tester.pumpAndSettle();
    expect(find.text('One idea: clear scope.'), findsOneWidget);
    expect(find.textContaining('mobile, web and embedded'), findsOneWidget);
    expect(find.byType(TeamCard), findsNWidgets(2));
    expect(AboutPage.route, '/about');
  });
}
