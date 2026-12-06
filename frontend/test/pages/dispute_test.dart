import 'dart:convert';

import 'package:devlink/services/auth_http.dart' show AuthHttp;
import 'package:devlink/services/http/refresh_lock_io.dart';
import 'package:devlink/services/project_service.dart' show ProjectResponse;
import 'package:devlink/theme/app_theme.dart';
import 'package:devlink/widgets/dl/dispute_widgets.dart';
import 'package:devlink/widgets/dl/engagement_widgets.dart' show DLTimeline;
import 'package:devlink/widgets/dl/message_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> _case({bool open = true}) => {
      'entries': [
        {
          'id': 2,
          'kind': 'Decision',
          'decisionKind': 'AgreedWording',
          'requirement': 3,
          'text': 'A weekly summary is a PDF file.',
          'adminEmail': 'admin@devlink.test',
          'createdAt': '2026-12-06T10:00:00'
        },
        {
          'id': 1,
          'kind': 'Note',
          'decisionKind': null,
          'requirement': null,
          'text': 'Customer says requirement 3 was never discussed.',
          'adminEmail': 'admin@devlink.test',
          'createdAt': '2026-12-06T09:00:00'
        },
      ],
      'requirements': [
        {'id': 31, 'order': 1, 'text': 'Staff can record stock from a phone.'},
        {'id': 33, 'order': 3, 'text': 'The owner can export a weekly summary.'},
      ],
      'canDecide': open,
      'canMessage': open,
      'decisionKinds': decisionKinds,
    };

void main() {
  late AuthHttp previous;
  final posts = <http.Request>[];

  setUp(() {
    previous = AuthHttp.instance;
    posts.clear();
    AuthHttp.instance = AuthHttp(
      client: MockClient((request) async {
        if (request.method == 'POST') {
          posts.add(request);
          return http.Response(jsonEncode({'message': 'Decision recorded. Both parties were notified.'}), 200);
        }
        if (request.url.path.endsWith('/messages/unread')) return http.Response(jsonEncode({'total': 0, 'engagements': []}), 200);
        return http.Response(
            jsonEncode({
              'messages': [
                {'id': 1, 'mine': false, 'fromTeam': true, 'body': 'Please both confirm what export means.', 'createdAt': '2026-12-06T10:00:00'},
                {'id': 2, 'mine': false, 'fromTeam': false, 'body': 'Export means a CSV file.', 'createdAt': '2026-12-06T10:05:00'},
              ],
              'canSend': true,
              'maxLength': 2000,
              'otherLastReadId': 0
            }),
            200);
      }),
      lock: SingleProcessRefreshLock(),
      baseUrl: 'http://localhost:5133',
      clientHeader: 'web',
    );
  });

  tearDown(() => AuthHttp.instance = previous);

  Widget host(Widget child) => MaterialApp(theme: AppTheme.lightTheme, home: Scaffold(body: SingleChildScrollView(child: child)));

  testWidgets('the admin record lists each action with who and what, newest first', (tester) async {
    tester.view.physicalSize = const Size(1200, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(DLAdminCase(engagementId: 7, onChanged: () {}, load: (_) async => ProjectResponse(200, _case()))));
    await tester.pumpAndSettle();

    expect(find.text('Agreed wording · requirement 3'), findsOneWidget);
    expect(find.text('Private note'), findsOneWidget);
    expect(find.textContaining('admin@devlink.test'), findsNWidgets(2));
    expect(tester.getTopLeft(find.text('Agreed wording · requirement 3')).dy, lessThan(tester.getTopLeft(find.text('Private note')).dy));
    expect(find.text('Record a decision'), findsOneWidget);
    expect(find.text('Message both parties'), findsOneWidget);
  });

  testWidgets('a closed engagement only takes notes', (tester) async {
    await tester.pumpWidget(host(DLAdminCase(engagementId: 7, onChanged: () {}, load: (_) async => ProjectResponse(200, _case(open: false)))));
    await tester.pumpAndSettle();
    expect(find.text('Add a private note'), findsOneWidget);
    expect(find.text('Record a decision'), findsNothing);
    expect(find.text('Message both parties'), findsNothing);
  });

  testWidgets('a wording decision must name a requirement, then is sent with it', (tester) async {
    tester.view.physicalSize = const Size(1200, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    var changed = 0;
    await tester.pumpWidget(host(DLAdminCase(engagementId: 7, onChanged: () => changed++, load: (_) async => ProjectResponse(200, _case()))));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Record a decision'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, 'A weekly summary is a PDF file sent by email.');
    await tester.tap(find.text('Record decision'));
    await tester.pumpAndSettle();
    expect(find.text('Choose the requirement this decision is about.'), findsOneWidget);
    expect(posts, isEmpty);

    await tester.tap(find.byType(DropdownButtonFormField<int>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('3. The owner can export a weekly summary.').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Record decision'));
    await tester.pumpAndSettle();

    expect(posts.single.url.path, '/api/Admin/engagements/7/decisions');
    expect(jsonDecode(posts.single.body), {'kind': 'AgreedWording', 'criterionId': 33, 'text': 'A weekly summary is a PDF file sent by email.'});
    expect(changed, 1);
  });

  testWidgets('choosing cancellation warns and drops the requirement', (tester) async {
    tester.view.physicalSize = const Size(1200, 1400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(DLAdminCase(engagementId: 7, onChanged: () {}, load: (_) async => ProjectResponse(200, _case()))));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Record a decision'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancellation').last);
    await tester.pumpAndSettle();

    expect(find.text('This cancels the engagement for both parties. It cannot be undone.'), findsOneWidget);
    expect(find.byType(DropdownButtonFormField<int>), findsNothing);
    expect(find.text('Cancel engagement'), findsOneWidget);
  });

  testWidgets('a recorded decision shows in the timeline with its own icon', (tester) async {
    await tester.pumpWidget(host(const DLTimeline(events: [
      {'type': 'AdminDecision', 'message': 'Decision recorded by a DevLink admin: requirement 3 is waived.', 'actorName': 'DevLink team', 'createdAt': '2026-12-06T10:00:00'}
    ])));
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.gavel_rounded), findsOneWidget);
    expect(find.byIcon(Icons.circle_outlined), findsNothing);
  });

  testWidgets('parties see a team message labelled as from the DevLink team', (tester) async {
    await tester.pumpWidget(host(const DLMessageThread(engagementId: 7, otherName: 'Salon Owner')));
    await tester.pumpAndSettle();

    expect(find.text('Message from the DevLink team'), findsOneWidget);
    expect(find.textContaining('DevLink team ·'), findsOneWidget);
    expect(find.textContaining('Salon Owner ·'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
