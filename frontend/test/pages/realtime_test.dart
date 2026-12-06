import 'dart:convert';

import 'package:devlink/services/auth_http.dart' show AuthHttp;
import 'package:devlink/services/http/refresh_lock_io.dart';
import 'package:devlink/services/realtime_service.dart';
import 'package:devlink/theme/app_theme.dart';
import 'package:devlink/widgets/dl/message_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late AuthHttp previous;
  final requests = <http.Request>[];
  var unread = 0;

  setUp(() {
    previous = AuthHttp.instance;
    requests.clear();
    unread = 0;
    AuthHttp.instance = AuthHttp(
      client: MockClient((request) async {
        requests.add(request);
        if (request.url.path.endsWith('/messages/unread')) return http.Response(jsonEncode({'total': unread, 'engagements': []}), 200);
        if (request.method == 'POST') return http.Response(jsonEncode({'unread': 0}), 200);
        return http.Response(
            jsonEncode({
              'messages': [
                {'id': 1, 'mine': false, 'body': 'Can you share the staging link?', 'createdAt': '2026-12-03T10:00:00'}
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

  tearDown(() {
    AuthHttp.instance = previous;
    Realtime.instance.connected.value = false;
  });

  Widget thread() => MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(body: SingleChildScrollView(child: DLMessageThread(engagementId: 7, otherName: 'Salon Owner'))),
      );

  int fetches() => requests.where((r) => r.method == 'GET' && r.url.path.endsWith('/7/messages')).length;

  test('a hub refusal shows the server\'s own words', () {
    expect(Realtime.refusalText("An unexpected error occurred invoking 'SendMessage' on the server. HubException: Write a message first."),
        'Write a message first.');
    expect(Realtime.refusalText(null), 'Something went wrong. Please try again.');
  });

  testWidgets('a pushed message for this engagement appears at once and is marked read', (tester) async {
    await tester.pumpWidget(thread());
    await tester.pumpAndSettle();

    Realtime.instance.debugEmit(const RealtimeEvent(RealtimeEvent.message,
        {'engagementId': 7, 'id': 2, 'mine': false, 'body': 'The menu is ready.', 'createdAt': '2026-12-03T10:06:00'}));
    Realtime.instance.debugEmit(const RealtimeEvent(RealtimeEvent.message,
        {'engagementId': 8, 'id': 3, 'mine': false, 'body': 'Another engagement.', 'createdAt': '2026-12-03T10:07:00'}));
    // The same message again (for example from a poll) is not shown twice.
    Realtime.instance.debugEmit(const RealtimeEvent(RealtimeEvent.message,
        {'engagementId': 7, 'id': 2, 'mine': false, 'body': 'The menu is ready.', 'createdAt': '2026-12-03T10:06:00'}));
    await tester.pumpAndSettle();

    expect(find.text('The menu is ready.'), findsOneWidget);
    expect(find.text('Another engagement.'), findsNothing);
    expect(requests.where((r) => r.url.path.endsWith('/messages/read')).map((r) => jsonDecode(r.body)['lastSeenId']), [1, 2]);
  });

  testWidgets('while connected it polls once a minute; when the connection drops it polls every 5 seconds', (tester) async {
    Realtime.instance.connected.value = true;
    await tester.pumpWidget(thread());
    await tester.pumpAndSettle();
    final start = fetches();

    await tester.pump(const Duration(seconds: 55));
    expect(fetches(), start);
    await tester.pump(const Duration(seconds: 5));
    expect(fetches(), start + 1);

    Realtime.instance.connected.value = false;
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 5));
    expect(fetches(), start + 3);

    // Coming back fetches what was missed.
    Realtime.instance.debugEmit(const RealtimeEvent(RealtimeEvent.reconnected));
    await tester.pump();
    expect(fetches(), start + 4);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('the unread badge reloads when the server says so', (tester) async {
    Realtime.instance.connected.value = true;
    await tester.pumpWidget(const MaterialApp(home: Scaffold(body: DLUnreadMessagesBadge(child: Icon(Icons.mail_outline)))));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsNothing);

    unread = 2;
    Realtime.instance.debugEmit(const RealtimeEvent(RealtimeEvent.unread));
    await tester.pumpAndSettle();
    expect(find.text('2'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
  });
}
