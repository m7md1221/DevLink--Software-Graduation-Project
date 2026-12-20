import 'dart:convert';

import 'package:devlink/pages/admin/admin_support_page.dart';
import 'package:devlink/services/auth_http.dart' show AuthHttp;
import 'package:devlink/services/http/refresh_lock_io.dart';
import 'package:devlink/services/realtime_service.dart';
import 'package:devlink/theme/app_theme.dart';
import 'package:devlink/widgets/dl/health_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

Map<String, dynamic> _health({bool dbOk = true, String email = 'working'}) => {
      'checkedAt': '2026-12-08T10:00:00Z',
      'api': {'startedAt': '2026-12-08T05:00:00Z', 'uptimeMinutes': 312},
      'database': {'ok': dbOk, 'ms': 4},
      'live': {'connections': 3},
      'sessions': {'active': 5, 'web': 4, 'mobile': 1},
      'email': {'status': email, 'waiting': 0},
      'ai': {'configured': false},
      'security24h': {'failedLogins': 2, 'lockouts': 1, 'tokenReuse': 0, 'rateLimited': 6, 'csrfRejected': 1},
      'accounts': {'lockedNow': 1, 'suspended': 2},
    };

void main() {
  Widget host(Widget child) => MaterialApp(theme: AppTheme.lightTheme, home: Scaffold(body: SingleChildScrollView(child: child)));

  test('uptime reads in minutes, hours or days', () {
    expect(uptimeLabel(42), '42 min');
    expect(uptimeLabel(312), '5 h 12 min');
    expect(uptimeLabel(60 * 24), '1 day');
    expect(uptimeLabel(60 * 24 * 3 + 5), '3 days');
  });

  testWidgets('the admin sees the system and the last day of security events as counts', (tester) async {
    var refreshed = 0;
    await tester.pumpWidget(host(DLSystemHealth(data: _health(), onRefresh: () => refreshed++)));

    expect(find.text('System health'), findsOneWidget);
    expect(find.text('Running for 5 h 12 min'), findsOneWidget);
    expect(find.text('Answered in 4 ms'), findsOneWidget);
    expect(find.text('Web 4 · app 1'), findsOneWidget);
    expect(find.text('No key: AI buttons stay hidden'), findsOneWidget);
    expect(find.text('Security, last 24 hours'), findsOneWidget);
    expect(find.text('Lockouts: 1'), findsOneWidget);
    expect(find.text('7'), findsOneWidget); // rate limited + CSRF
    expect(find.text('Locked now · 2 suspended'), findsOneWidget);

    await tester.tap(find.text('Check again'));
    expect(refreshed, 1);
  });

  testWidgets('a database that does not answer shows as down', (tester) async {
    await tester.pumpWidget(host(DLSystemHealth(data: _health(dbOk: false))));
    expect(find.text('Down'), findsOneWidget);
    expect(find.text('Not reachable'), findsOneWidget);
    expect(find.text('Check again'), findsNothing);
  });

  testWidgets('email shows as working, not configured or failing', (tester) async {
    for (final (status, text) in [('working', 'Working'), ('notConfigured', 'Not configured'), ('failing', 'Failing')]) {
      await tester.pumpWidget(host(DLSystemHealth(data: _health(email: status))));
      expect(find.text(text), findsOneWidget);
    }
  });

  group('support', () {
    late AuthHttp previous;
    var fetches = 0;
    var subjects = <String>['Login help'];

    setUp(() {
      previous = AuthHttp.instance;
      fetches = 0;
      subjects = ['Login help'];
      AuthHttp.instance = AuthHttp(
        client: MockClient((request) async {
          if (request.url.path.endsWith('/api/Support/all')) {
            fetches++;
            return http.Response(
                jsonEncode({
                  'messages': [
                    for (var i = 0; i < subjects.length; i++)
                      {'id': i + 1, 'name': 'Member', 'subject': subjects[i], 'message': 'Please help', 'status': 'New', 'createdAt': '2026-12-08T09:00:00'}
                  ]
                }),
                200);
          }
          return http.Response('{}', 200);
        }),
        lock: SingleProcessRefreshLock(),
        baseUrl: 'http://localhost:5133',
        clientHeader: 'web',
      );
    });

    tearDown(() => AuthHttp.instance = previous);

    testWidgets('a new request appears on the admin page without a reload', (tester) async {
      tester.view.physicalSize = const Size(1400, 1000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(MaterialApp(theme: AppTheme.lightTheme, home: const AdminSupportPage()));
      await tester.pumpAndSettle();
      expect(fetches, 1);
      expect(find.textContaining('Login help'), findsWidgets);
      expect(find.textContaining('Invoice question'), findsNothing);

      subjects = ['Invoice question', 'Login help'];
      Realtime.instance.debugEmit(const RealtimeEvent(RealtimeEvent.support));
      await tester.pumpAndSettle();
      expect(fetches, 2);
      expect(find.textContaining('Invoice question'), findsWidgets);

      // Other events leave the page alone.
      Realtime.instance.debugEmit(const RealtimeEvent(RealtimeEvent.unread));
      await tester.pumpAndSettle();
      expect(fetches, 2);
      await tester.pumpWidget(const SizedBox());
    });
  });
}
