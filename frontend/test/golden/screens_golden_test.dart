// Golden images of the key screens at 360 and 1280 px, with the real Plex fonts and icons.
// Regenerate after an intended visual change: flutter test --update-goldens test/golden
import 'dart:convert';
import 'dart:io';

import 'package:devlink/pages/Common/active_work_page.dart';
import 'package:devlink/pages/Common/engagement_page.dart';
import 'package:devlink/pages/Common/welcome_page.dart';
import 'package:devlink/pages/Common/forgot_password_page.dart';
import 'package:devlink/pages/Common/login_page.dart';
import 'package:devlink/pages/Common/signup_page.dart';
import 'package:devlink/pages/Common/verify_code_page.dart';
import 'package:devlink/pages/Customer/compare_applicants_page.dart';
import 'package:devlink/pages/Customer/review_delivery_page.dart';
import 'package:devlink/pages/Programmer/delivery_form_page.dart';
import 'package:devlink/services/auth_http.dart' show AuthHttp;
import 'package:devlink/services/http/refresh_lock_io.dart';
import 'package:devlink/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Future<void> _loadFonts() async {
  Future<ByteData> asset(String name) async => ByteData.sublistView(File('assets/fonts/$name').readAsBytesSync());
  final sans = FontLoader('IBMPlexSans');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    sans.addFont(asset('IBMPlexSans-$w.ttf'));
  }
  await sans.load();
  final arabic = FontLoader('IBMPlexSansArabic');
  for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold']) {
    final file = File('assets/fonts/IBMPlexSansArabic-$w.ttf');
    if (file.existsSync()) arabic.addFont(asset('IBMPlexSansArabic-$w.ttf'));
  }
  await arabic.load();
  final root = Platform.environment['FLUTTER_ROOT'] ?? '';
  final icons = File('$root/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  if (icons.existsSync()) {
    await (FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(icons.readAsBytesSync())))).load();
  }
}

Map<String, dynamic> _criterion(int id, int order, String text, String status, {String? claim, String? evidence, String? note}) =>
    {'id': id, 'order': order, 'text': text, 'status': status, 'waived': false, 'claim': claim, 'evidence': evidence, 'reviewNote': note};

Map<String, dynamic> _engagement(
        {String role = 'customer', String status = 'Delivered', Map<String, bool>? actions, List<Map<String, dynamic>>? criteria}) =>
    {
      'id': 7,
      'projectId': 5,
      'projectTitle': 'Booking app for a dental clinic in Nablus',
      'status': status,
      'role': role,
      'customerName': 'Salon Owner',
      'programmerName': 'Yousef Dev',
      'agreedAmount': 750,
      'deadlineAt': '2026-12-20T10:00:00',
      'createdAt': '2026-11-28T09:30:00',
      'revisionsUsed': 1,
      'maxRevisions': 2,
      'criteriaTotal': 4,
      'criteriaAccepted': 2,
      'criteriaMet': null,
      'cancellation': null,
      'criteria': criteria ??
          [
            _criterion(11, 1, 'A patient can book a visit from a phone in under two minutes.', 'Accepted',
                claim: 'Met', evidence: 'https://clinic-demo.example.test/book'),
            _criterion(12, 2, 'The clinic gets a reminder list every evening at 6 pm.', 'Accepted',
                claim: 'Met', evidence: 'Sent by email at 18:00; see the sample.'),
            _criterion(13, 3, 'Patients get an SMS reminder the day before their visit.', 'InReview',
                claim: 'NotMet', evidence: 'The SMS provider needs an account in the owner’s name.'),
            _criterion(14, 4, 'Two patients cannot book the same slot at once.', 'InReview',
                claim: 'Met', evidence: 'Tested with two phones at the same time.'),
          ],
      'deliveries': [
        {
          'round': 2,
          'note': 'Fixed the reminders; the SMS part needs the clinic’s account.',
          'createdAt': '2026-11-28T12:00:00',
          'reviewedAt': null,
          'metCount': 1,
          'itemCount': 2
        }
      ],
      'timeline': [
        {
          'type': 'Started',
          'message': 'Application accepted and work started. Agreed amount \$750, due in 21 days.',
          'actorName': 'Salon Owner',
          'createdAt': '2026-11-28T09:30:00'
        },
        {
          'type': 'Delivered',
          'message': 'Delivery 1 submitted: 4 of 4 requirements marked met.',
          'actorName': 'Yousef Dev',
          'createdAt': '2026-11-28T10:30:00'
        },
        {
          'type': 'RevisionRequested',
          'message': 'Revision 1 of 2 requested: 2 requirements need changes, 2 accepted.',
          'actorName': 'Salon Owner',
          'createdAt': '2026-11-28T11:00:00'
        },
        {
          'type': 'Delivered',
          'message': 'Delivery 2 submitted: 1 of 2 requirements marked met.',
          'actorName': 'Yousef Dev',
          'createdAt': '2026-11-28T12:00:00'
        },
      ],
      'actions': actions ?? {'canReview': true, 'canRequestRevision': true, 'canRequestCancellation': true},
    };

Map<String, dynamic> _applicant(int id, String name, int willMeet, int clarify, double amount, int days, {bool verified = false}) => {
      'applicationId': id,
      'programmerId': id,
      'programmerName': name,
      'status': 'Pending',
      'submittedAt': '2026-11-28T09:0$id:00',
      'amount': amount,
      'durationDays': days,
      'coverage': {'willMeet': willMeet, 'needsClarification': clarify, 'proposeChange': 0, 'total': 5},
      'rating': null,
      'isVerified': verified,
    };

http.Response _json(Object body) =>
    http.Response.bytes(utf8.encode(jsonEncode(body)), 200, headers: {'content-type': 'application/json; charset=utf-8'});

void main() {
  late AuthHttp previous;

  setUpAll(_loadFonts);

  setUp(() {
    previous = AuthHttp.instance;
    AuthHttp.instance = AuthHttp(
      client: MockClient((request) async {
        final p = request.url.path;
        if (p.endsWith('/applicants')) {
          return _json({
            'applicants': [
              _applicant(1, 'Yousef Dev', 4, 1, 750, 21, verified: true),
              _applicant(2, 'Hala Codes', 5, 0, 680, 28),
              _applicant(3, 'A programmer with a very long display name', 3, 2, 1200, 14),
            ]
          });
        }
        if (p.endsWith('/Engagements/mine')) {
          return _json({
            'engagements': [
              {
                'id': 7,
                'projectTitle': 'Booking app for a dental clinic in Nablus',
                'status': 'Delivered',
                'role': 'customer',
                'otherPartyName': 'Yousef Dev',
                'criteriaTotal': 4,
                'criteriaAccepted': 2,
                'revisionsUsed': 1,
                'deadlineAt': '2026-12-20T10:00:00',
                'needsMyAction': true
              },
              {
                'id': 8,
                'projectTitle': 'Website for a carpentry workshop in Jenin',
                'status': 'Active',
                'role': 'customer',
                'otherPartyName': 'Hala Codes',
                'criteriaTotal': 4,
                'criteriaAccepted': 0,
                'revisionsUsed': 0,
                'deadlineAt': '2026-12-12T10:00:00',
                'needsMyAction': false
              },
              {
                'id': 9,
                'projectTitle': 'Online ordering for a falafel shop',
                'status': 'Completed',
                'role': 'customer',
                'otherPartyName': 'Yousef Dev',
                'criteriaTotal': 4,
                'criteriaAccepted': 4,
                'criteriaMet': 4,
                'revisionsUsed': 1,
                'deadlineAt': '2026-12-01T10:00:00',
                'needsMyAction': false
              },
            ]
          });
        }
        if (p.contains('/Engagements/')) return _json(_engagement());
        return http.Response('{}', 200);
      }),
      lock: SingleProcessRefreshLock(),
      baseUrl: 'http://localhost:5133',
      clientHeader: 'web',
    );
  });

  tearDown(() => AuthHttp.instance = previous);

  Future<void> shoot(WidgetTester tester, Widget page, String name, double width,
      {bool dark = false, Future<void> Function(WidgetTester)? act, double? height}) async {
    tester.view.physicalSize = Size(width, height ?? (width < 400 ? 1600 : 1100));
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      home: page,
    ));
    await tester.pumpAndSettle();
    // Decode every photo for real first, so a shot never depends on whether decoding happened to finish.
    await tester.runAsync(() async {
      for (final e in find.byType(Image).evaluate()) {
        await precacheImage((e.widget as Image).image, e);
      }
    });
    await tester.pumpAndSettle();
    if (act != null) {
      await act(tester);
      await tester.pumpAndSettle();
    }
    expect(tester.takeException(), isNull, reason: 'no overflow or layout errors at $width px');
    await expectLater(find.byType(MaterialApp), matchesGoldenFile('goldens/$name-${width.toInt()}${dark ? '-dark' : ''}.png'));
  }

  for (final width in [360.0, 1280.0]) {
    testWidgets('engagement page at $width', (t) => shoot(t, const EngagementPage(engagementId: 7), 'engagement', width));
    testWidgets('engagement page dark at $width', (t) => shoot(t, const EngagementPage(engagementId: 7), 'engagement', width, dark: true));
    testWidgets(
        'compare applicants at $width',
        (t) => shoot(t, const CompareApplicantsPage(projectId: 5, projectTitle: 'Booking app for a dental clinic in Nablus', currentUserId: 9),
            'compare', width));
    testWidgets(
        'compare applicants dark at $width',
        (t) => shoot(t, const CompareApplicantsPage(projectId: 5, projectTitle: 'Booking app for a dental clinic in Nablus', currentUserId: 9),
            'compare', width,
            dark: true));
    testWidgets('review delivery at $width', (t) => shoot(t, ReviewDeliveryPage(engagement: _engagement()), 'review', width));
    testWidgets('review delivery dark at $width', (t) => shoot(t, ReviewDeliveryPage(engagement: _engagement()), 'review', width, dark: true));
    testWidgets('delivery form at $width', (t) {
      final e = _engagement(role: 'programmer', status: 'Active', actions: {
        'canDeliver': true
      }, criteria: [
        _criterion(13, 3, 'Patients get an SMS reminder the day before their visit.', 'NeedsRevision', note: 'Please connect a test SMS account.'),
        _criterion(14, 4, 'Two patients cannot book the same slot at once.', 'NeedsRevision', note: 'Two phones still booked 10:00.'),
      ]);
      return shoot(t, DeliveryFormPage(engagement: e), 'delivery', width);
    });
    // The chosen answer must be obvious at a glance (selected chip state).
    testWidgets(
        'review with choices at $width',
        (t) => shoot(t, ReviewDeliveryPage(engagement: _engagement()), 'review-chosen', width, act: (t) async {
              await t.tap(find.text('Accept').first);
              await t.tap(find.text('Needs revision').last);
            }));
    testWidgets('delivery with choices at $width', (t) {
      final e = _engagement(role: 'programmer', status: 'Active', actions: {
        'canDeliver': true
      }, criteria: [
        _criterion(13, 3, 'Patients get an SMS reminder the day before their visit.', 'NeedsRevision', note: 'Please connect a test SMS account.'),
        _criterion(14, 4, 'Two patients cannot book the same slot at once.', 'NeedsRevision'),
      ]);
      return shoot(t, DeliveryFormPage(engagement: e), 'delivery-chosen', width, act: (t) async {
        await t.tap(find.text('Met').first);
        await t.tap(find.text('Not met').last);
      });
    });
    testWidgets('welcome at $width', (t) => shoot(t, const WelcomePage(), 'welcome', width, height: width < 400 ? 2560 : 1300));
    testWidgets('welcome dark at $width', (t) => shoot(t, const WelcomePage(), 'welcome', width, dark: true, height: width < 400 ? 2560 : 1300));
    // Auth screens share one layout: two columns from 1024 px, stacked below.
    for (final dark in [false, true]) {
      final d = dark ? ' dark' : '';
      final h = width < 400 ? 1500.0 : 900.0;
      testWidgets('sign in$d at $width', (t) => shoot(t, const LoginPage(userType: 'Customer'), 'auth-sign-in', width, dark: dark, height: h));
      testWidgets('sign up$d at $width', (t) => shoot(t, const SignUpPage(), 'auth-sign-up', width, dark: dark, height: h + 100));
      testWidgets('verify email$d at $width',
          (t) => shoot(t, const VerifyCodePage(email: 'synthetic.user@example.test', userType: 'Customer', expiresInMinutes: 10), 'auth-verify', width, dark: dark, height: h));
      testWidgets('forgot password$d at $width',
          (t) => shoot(t, const ForgotPasswordPage(userType: 'Customer'), 'auth-forgot', width, dark: dark, height: h));
    }
    testWidgets('active work at $width', (t) => shoot(t, const ActiveWorkPage(), 'active-work', width));
  }
}
