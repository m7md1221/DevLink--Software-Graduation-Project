import 'dart:convert';

import 'package:devlink/services/auth_http.dart' show AuthHttp;
import 'package:devlink/services/http/refresh_lock_io.dart';
import 'package:devlink/theme/app_theme.dart';
import 'package:devlink/widgets/dl/message_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late AuthHttp previous;
  final requests = <http.Request>[];
  var thread = <Map<String, dynamic>>[];
  var canSend = true;

  setUp(() {
    previous = AuthHttp.instance;
    requests.clear();
    canSend = true;
    thread = [
      {'id': 1, 'mine': false, 'body': 'Can you share the staging link?', 'createdAt': '2026-12-03T10:00:00'},
    ];
    AuthHttp.instance = AuthHttp(
      client: MockClient((request) async {
        requests.add(request);
        if (request.method == 'POST' && request.url.path.endsWith('/messages')) {
          final body = (jsonDecode(request.body) as Map)['body'] as String;
          final sent = {'id': thread.length + 1, 'mine': true, 'body': body, 'createdAt': '2026-12-03T10:05:00'};
          thread.add(sent);
          return http.Response(jsonEncode(sent), 200);
        }
        if (request.method == 'POST') return http.Response(jsonEncode({'unread': 0}), 200);
        final after = int.tryParse(request.url.queryParameters['after'] ?? '');
        final rows = after == null ? thread : thread.where((m) => (m['id'] as int) > after).toList();
        return http.Response(jsonEncode({'messages': rows, 'canSend': canSend, 'maxLength': 2000, 'otherLastReadId': 0}), 200);
      }),
      lock: SingleProcessRefreshLock(),
      baseUrl: 'http://localhost:5133',
      clientHeader: 'web',
    );
  });

  tearDown(() => AuthHttp.instance = previous);

  Widget host() => MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: SingleChildScrollView(
            child: DLMessageThread(engagementId: 7, otherName: 'Salon Owner', pollEvery: Duration(seconds: 5)),
          ),
        ),
      );

  testWidgets('the thread loads, marks messages read and sends plain text', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    expect(find.text('Can you share the staging link?'), findsOneWidget);
    expect(requests.where((r) => r.url.path.endsWith('/messages/read')).map((r) => jsonDecode(r.body)['lastSeenId']), [1]);

    await tester.enterText(find.byType(TextField), '  It is on the usual address.  ');
    await tester.tap(find.byTooltip('Send message'));
    await tester.pumpAndSettle();
    expect(find.text('It is on the usual address.'), findsOneWidget);
    expect(find.textContaining('You ·'), findsOneWidget);
    final sent = requests.lastWhere((r) => r.method == 'POST' && r.url.path.endsWith('/7/messages'));
    expect(jsonDecode(sent.body), {'body': 'It is on the usual address.'});
  });

  testWidgets('polling picks up only new messages', (tester) async {
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    thread.add({'id': 2, 'mine': false, 'body': 'Also, is the menu ready?', 'createdAt': '2026-12-03T10:06:00'});
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    expect(find.text('Also, is the menu ready?'), findsOneWidget);
    expect(find.text('Can you share the staging link?'), findsOneWidget);
    expect(requests.any((r) => r.url.queryParameters['after'] == '1'), isTrue);
  });

  testWidgets('a cancelled engagement shows its history without an input', (tester) async {
    canSend = false;
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    expect(find.text('Can you share the staging link?'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
    expect(find.textContaining('takes no new messages'), findsOneWidget);
  });
}
