import 'dart:convert';

import 'package:devlink/pages/Common/engagement_page.dart';
import 'package:devlink/services/auth_http.dart' show AuthHttp;
import 'package:devlink/services/http/refresh_lock_io.dart';
import 'package:devlink/theme/app_theme.dart';
import 'package:devlink/widgets/dl/review_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> _completed(Map<String, dynamic> reviews) => {
      'id': 7,
      'projectId': 5,
      'projectTitle': 'Booking site for a salon',
      'status': 'Completed',
      'role': 'customer',
      'customerName': 'Salon Owner',
      'programmerName': 'Yousef',
      'agreedAmount': 400,
      'deadlineAt': '2026-12-10T10:00:00',
      'createdAt': '2026-11-27T10:00:00',
      'completedAt': '2026-12-01T10:00:00',
      'revisionsUsed': 0,
      'maxRevisions': 2,
      'criteriaTotal': 1,
      'criteriaAccepted': 1,
      'criteriaMet': 1,
      'cancellation': null,
      'criteria': [
        {'id': 11, 'order': 1, 'text': 'A customer can book a slot from a phone.', 'status': 'Accepted'},
      ],
      'deliveries': [],
      'timeline': [],
      'actions': {},
      'reviews': reviews,
    };

void main() {
  late AuthHttp previous;
  final sent = <Map<String, dynamic>>[];
  Map<String, dynamic> served = {};

  setUp(() {
    previous = AuthHttp.instance;
    sent.clear();
    AuthHttp.instance = AuthHttp(
      client: MockClient((request) async {
        if (request.method == 'POST') {
          sent.add(jsonDecode(request.body) as Map<String, dynamic>);
          return http.Response(jsonEncode({'message': 'Thanks. Your review shows once the other side reviews.', 'revealed': false}), 200);
        }
        return http.Response(jsonEncode(served), 200);
      }),
      lock: SingleProcessRefreshLock(),
      baseUrl: 'http://localhost:5133',
      clientHeader: 'web',
    );
  });

  tearDown(() => AuthHttp.instance = previous);

  void wide(WidgetTester tester) {
    tester.view.physicalSize = const Size(1280, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
  }

  testWidgets('a review needs a rating and a comment before it is sent', (tester) async {
    wide(tester);
    served = _completed({
      'windowEndsAt': '2026-12-15T10:00:00',
      'revealed': false,
      'canReview': true,
      'mineSubmitted': false,
      'otherSubmitted': true,
      'fromCustomer': null,
      'fromProgrammer': null,
    });
    await tester.pumpWidget(MaterialApp(theme: AppTheme.lightTheme, home: const EngagementPage(engagementId: 7)));
    await tester.pumpAndSettle();

    expect(find.textContaining('Yousef has reviewed you'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Submit review'));
    await tester.pump();
    expect(find.text('Choose a rating from 1 to 5.'), findsOneWidget);

    await tester.tap(find.byTooltip('4 stars'));
    await tester.enterText(find.widgetWithText(TextField, 'Comment'), 'Short');
    await tester.tap(find.widgetWithText(FilledButton, 'Submit review'));
    await tester.pump();
    expect(find.text('Write a comment of 10–1000 characters.'), findsOneWidget);
    expect(sent, isEmpty);

    await tester.enterText(find.widgetWithText(TextField, 'Comment'), 'Clear notes and on time.');
    await tester.tap(find.widgetWithText(FilledButton, 'Submit review'));
    await tester.pumpAndSettle();
    expect(sent.single, {'rating': 4, 'comment': 'Clear notes and on time.'});
  });

  testWidgets('before the reveal only my own review shows', (tester) async {
    wide(tester);
    served = _completed({
      'windowEndsAt': '2026-12-15T10:00:00',
      'revealed': false,
      'canReview': false,
      'mineSubmitted': true,
      'otherSubmitted': false,
      'fromCustomer': {'rating': 5, 'comment': 'Great communication.', 'reviewerName': 'Salon Owner', 'createdAt': '2026-12-02T10:00:00'},
      'fromProgrammer': null,
    });
    await tester.pumpWidget(MaterialApp(theme: AppTheme.lightTheme, home: const EngagementPage(engagementId: 7)));
    await tester.pumpAndSettle();

    expect(find.textContaining('Your review shows once Yousef reviews'), findsOneWidget);
    expect(find.text('Your review'), findsOneWidget);
    expect(find.text('From the programmer'), findsNothing);
    expect(find.text('Submit review'), findsNothing);
    expect(find.bySemanticsLabel('Rated 5 out of 5'), findsOneWidget);
  });

  testWidgets('profiles show the average, or New on DevLink', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: const Scaffold(
        body: Column(children: [
          DLRatingSummary(reviews: {'average': null, 'count': 0}),
          DLProfileReviews(reviews: {
            'average': 4.5,
            'count': 2,
            'reviews': [
              {
                'rating': 4,
                'comment': 'Solid work.',
                'reviewerName': 'Salon Owner',
                'createdAt': '2026-12-02T10:00:00',
                'projectTitle': 'Booking site',
                'criteriaMet': 3,
                'criteriaTotal': 4,
              },
            ],
          }),
        ]),
      ),
    ));

    expect(find.text('New on DevLink'), findsOneWidget);
    expect(find.text('4.5 from 2 reviews'), findsOneWidget);
    expect(find.text('Booking site · Criteria met 3/4'), findsOneWidget);
  });
}
