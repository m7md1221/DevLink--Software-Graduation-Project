import 'dart:convert';

import 'package:devlink/pages/Customer/compare_applicants_page.dart';
import 'package:devlink/services/auth_http.dart' show AuthHttp;
import 'package:devlink/services/http/refresh_lock_io.dart';
import 'package:devlink/theme/app_theme.dart';
import 'package:devlink/widgets/dl/points_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

final _rising = <String, dynamic>{
  'points': 140,
  'level': 'Rising',
  'nextLevel': 'Trusted',
  'pointsToNext': 160,
  'breakdown': [
    {'rule': 'completed', 'count': 2, 'points': 20},
    {'rule': 'requirement', 'count': 6, 'points': 30},
    {'rule': 'cancelled', 'count': 1, 'points': -30},
  ],
};

Map<String, dynamic> _applicant(int id, String name, Map<String, dynamic>? points) => {
      'applicationId': id,
      'programmerId': id,
      'programmerName': name,
      'status': 'Pending',
      'submittedAt': '2026-11-24T16:00:00',
      'amount': 400,
      'durationDays': 14,
      'coverage': {'willMeet': 2, 'needsClarification': 0, 'proposeChange': 0, 'total': 2},
      'rating': null,
      'isVerified': false,
      'points': points,
    };

Widget _app(Widget home) => MaterialApp(theme: AppTheme.lightTheme, home: home);

void main() {
  test('the label reads "Level · n pts" and a missing summary counts as New', () {
    expect(pointsLabel(_rising), 'Rising · 140 pts');
    expect(pointsLabel(null), 'New');
  });

  testWidgets('the profile card shows the level, the way to the next one and each signed line', (tester) async {
    var opened = false;
    await tester.pumpWidget(_app(Scaffold(body: SingleChildScrollView(child: DLPointsCard(points: _rising, onHowItWorks: () => opened = true)))));

    expect(find.text('Level: Rising'), findsOneWidget);
    expect(find.text('140 points'), findsOneWidget);
    expect(find.text('160 points to Trusted.'), findsOneWidget);
    expect(find.text('+30'), findsOneWidget);
    expect(find.text('-30'), findsOneWidget);
    expect(find.text("Cancelled at the programmer's request (1)"), findsOneWidget);

    await tester.tap(find.text('How points work'));
    expect(opened, isTrue);
  });

  testWidgets('the top level has no next step', (tester) async {
    await tester.pumpWidget(_app(const Scaffold(body: DLPointsCard(points: {'points': 900, 'level': 'Expert', 'nextLevel': null, 'pointsToNext': 0, 'breakdown': []}))));
    expect(find.text('The highest level.'), findsOneWidget);
    expect(find.text('How points work'), findsNothing);
  });

  testWidgets('"How points work" lists the rules and levels the server sends, once', (tester) async {
    var calls = 0;
    Future<Map<String, dynamic>?> load() async {
      calls++;
      return {
        'rules': [
          {'rule': 'completed', 'points': 10},
          {'rule': 'cancelled', 'points': -30},
        ],
        'levels': [
          {'name': 'New', 'from': 0, 'to': 99},
          {'name': 'Expert', 'from': 700, 'to': null},
        ],
      };
    }

    await tester.pumpWidget(_app(HowPointsWorkPage(load: load)));
    await tester.pumpAndSettle();
    expect(find.text('Completed engagements'), findsOneWidget);
    expect(find.text('+10'), findsOneWidget);
    expect(find.text('-30'), findsOneWidget);
    expect(find.text('0–99 points'), findsOneWidget);
    expect(find.text('700 points or more'), findsOneWidget);

    await tester.pumpWidget(_app(HowPointsWorkPage(load: load)));
    await tester.pumpAndSettle();
    expect(calls, 1);
  });

  testWidgets('"How points work" says so when the rules cannot be loaded', (tester) async {
    await tester.pumpWidget(_app(HowPointsWorkPage(load: () async => null)));
    await tester.pumpAndSettle();
    expect(find.text('Could not load the rules. Try again later.'), findsOneWidget);
  });

  group('compare view', () {
    late AuthHttp previous;
    final requested = <Uri>[];

    setUp(() {
      previous = AuthHttp.instance;
      requested.clear();
      AuthHttp.instance = AuthHttp(
        client: MockClient((request) async {
          requested.add(request.url);
          if (request.url.path.endsWith('/applicants')) {
            final rows = request.url.queryParameters['sort'] == 'points'
                ? [_applicant(2, 'Hala', _rising), _applicant(1, 'Yousef', null)]
                : [_applicant(1, 'Yousef', null), _applicant(2, 'Hala', _rising)];
            return http.Response(jsonEncode({'applicants': rows}), 200);
          }
          return http.Response('{}', 200);
        }),
        lock: SingleProcessRefreshLock(),
        baseUrl: 'http://localhost:5133',
        clientHeader: 'web',
      );
    });

    tearDown(() => AuthHttp.instance = previous);

    testWidgets('shows each level and sorts by points, highest first', (tester) async {
      tester.view.physicalSize = const Size(1400, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(_app(const CompareApplicantsPage(projectId: 5, projectTitle: 'Booking site', currentUserId: 9)));
      await tester.pumpAndSettle();

      expect(find.text('Rising · 140 pts'), findsOneWidget);
      expect(find.widgetWithText(DLLevelChip, 'New'), findsOneWidget);

      await tester.ensureVisible(find.text('Level'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Level'));
      await tester.pumpAndSettle();
      expect(requested.last.queryParameters['sort'], 'points');
      expect(requested.last.queryParameters['dir'], 'desc');
    });
  });
}
