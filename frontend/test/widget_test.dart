import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:devlink/main.dart';
import 'package:devlink/pages/Common/login_page.dart';
import 'package:devlink/services/auth_http.dart' show AuthHttp;
import 'package:devlink/services/http/refresh_lock_io.dart';
import 'package:flutter/material.dart';

void _noSession() {
  // No refresh cookie: start-up finds no session (M2.12).
  AuthHttp.instance = AuthHttp(
    client: MockClient((_) async => http.Response('{"errorCode":"SESSION_EXPIRED","message":"Your session has expired."}', 401)),
    lock: SingleProcessRefreshLock(),
    baseUrl: 'http://localhost:5133',
    clientHeader: 'web',
  );
}

void main() {
  testWidgets('the welcome page offers customers and programmers, not admins', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    _noSession();

    await tester.pumpWidget(const DevLinkApp());
    await tester.pumpAndSettle();

    expect(find.text('Customer'), findsOneWidget);
    expect(find.text('Programmer'), findsOneWidget);
    expect(find.text('Admin'), findsNothing);
    expect(find.textContaining('Projects with clear scope'), findsOneWidget);
    // The header repeats the main action and links to the sections.
    expect(find.text('Get started'), findsWidgets);
    expect(find.text('How it works'), findsWidgets);
    // Staff reach their sign-in through a small footer link only.
    expect(find.text('Staff sign in'), findsOneWidget);
  });

  testWidgets('/admin opens the staff sign-in when nobody is signed in', (WidgetTester tester) async {
    _noSession();
    tester.binding.platformDispatcher.defaultRouteNameTestValue = '/admin';
    addTearDown(tester.binding.platformDispatcher.clearDefaultRouteNameTestValue);

    await tester.pumpWidget(const DevLinkApp());
    await tester.pumpAndSettle();

    final login = tester.widget<LoginPage>(find.byType(LoginPage));
    expect(login.userType, 'Admin');
  });
}
