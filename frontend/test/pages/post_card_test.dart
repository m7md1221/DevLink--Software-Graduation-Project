// M2.12-lite: KI-60 (no verified badge on post cards) and KI-56 (no apply on programmer-owned posts).
import 'package:devlink/l10n/language.dart';
import 'package:devlink/models/post_model.dart';
import 'package:devlink/pages/Customer/widgets/post_card.dart';
import 'package:devlink/services/auth_http.dart' show AuthHttp;
import 'package:devlink/services/http/refresh_lock_io.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

PostModel post({required String authorType, bool isMine = false}) => PostModel(
      id: 1,
      userId: 2,
      authorName: 'Synthetic Author',
      authorType: authorType,
      content: 'A small website for a bakery',
      createdAt: DateTime.utc(2026, 11, 21),
      imageCount: 0,
      likeCount: 0,
      commentCount: 0,
      applicationsCount: 0,
      isClosed: false,
      isLikedByMe: false,
      isMine: isMine,
      images: const [],
    );

Future<void> pumpCard(WidgetTester tester, PostModel p, {String viewer = 'Customer'}) async {
  await tester.pumpWidget(MaterialApp(
    home: Scaffold(
      body: SingleChildScrollView(
        child: PostCard(post: p, currentUserId: 3, currentUserType: viewer, onChanged: () {}),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

PostModel projectPost(String title, String content) => PostModel(
      id: 4,
      userId: 2,
      authorName: 'Synthetic Author',
      authorType: 'Customer',
      content: content,
      createdAt: DateTime.utc(2026, 11, 21),
      imageCount: 0,
      likeCount: 0,
      commentCount: 0,
      applicationsCount: 0,
      isClosed: false,
      isLikedByMe: false,
      isMine: false,
      images: const [],
      isProject: true,
      title: title,
      criteriaCount: 3,
    );

/// Pumps the card inside a right-to-left (Arabic) app, as the phone shows it.
Future<void> pumpArabicCard(WidgetTester tester, PostModel p) async {
  await languageManager.setLanguage('ar');
  await tester.pumpWidget(MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: Scaffold(
      body: SingleChildScrollView(
        child: PostCard(post: p, currentUserId: 3, currentUserType: 'Programmer', onChanged: () {}),
      ),
    ),
  ));
  await tester.pumpAndSettle();
}

TextDirection? directionOf(WidgetTester tester, String text) => tester.widget<Text>(find.text(text)).textDirection;

void main() {
  late AuthHttp previous;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    previous = AuthHttp.instance;
    // has-applied: the programmer hasn't applied yet.
    AuthHttp.instance = AuthHttp(
      client: MockClient((_) async => http.Response('{"hasApplied":false}', 200)),
      lock: SingleProcessRefreshLock(),
      baseUrl: 'http://localhost:5133',
      clientHeader: 'web',
    );
  });

  tearDown(() async {
    AuthHttp.instance = previous;
    await languageManager.setLanguage('en');
  });

  testWidgets('KI-60: a programmer author gets no verified badge', (tester) async {
    await pumpCard(tester, post(authorType: 'Programmer'));
    expect(find.byIcon(Icons.verified_rounded), findsNothing);
  });

  testWidgets('KI-60: a customer author gets no verified badge', (tester) async {
    await pumpCard(tester, post(authorType: 'Customer'));
    expect(find.byIcon(Icons.verified_rounded), findsNothing);
  });

  testWidgets('KI-56: a programmer sees "Apply" on a customer\'s post', (tester) async {
    await pumpCard(tester, post(authorType: 'Customer'), viewer: 'Programmer');
    expect(find.text('Apply'), findsOneWidget);
  });

  testWidgets('KI-56: a programmer sees no "Apply" on another programmer\'s post', (tester) async {
    await pumpCard(tester, post(authorType: 'Programmer'), viewer: 'Programmer');
    expect(find.text('Apply'), findsNothing);
  });

  testWidgets('KI-56: a customer never sees "Apply"', (tester) async {
    await pumpCard(tester, post(authorType: 'Customer'), viewer: 'Customer');
    expect(find.text('Apply'), findsNothing);
  });

  testWidgets('an English project title and description keep their full stop at the end on an Arabic page', (tester) async {
    const title = 'Water tank level display for a family building.';
    const content = 'Climbing up to check every day is not safe for my parents.';
    await pumpArabicCard(tester, projectPost(title, content));
    expect(Directionality.of(tester.element(find.text(title))), TextDirection.rtl);
    expect(directionOf(tester, title), TextDirection.ltr);
    expect(directionOf(tester, content), TextDirection.ltr);
  });

  testWidgets('an Arabic project title stays right-to-left on an Arabic page', (tester) async {
    const title = 'تطبيق حجز لعيادة أسنان.';
    await pumpArabicCard(tester, projectPost(title, 'وصف قصير.'));
    expect(directionOf(tester, title), TextDirection.rtl);
  });

  testWidgets('an English ordinary post keeps its full stop at the end on an Arabic page', (tester) async {
    await pumpArabicCard(tester, post(authorType: 'Programmer'));
    expect(directionOf(tester, 'A small website for a bakery'), TextDirection.ltr);
  });
}
