import 'dart:convert';

import 'package:devlink/pages/Common/forgot_password_page.dart';
import 'package:devlink/pages/Common/reset_verify_page.dart';
import 'package:devlink/services/auth_http.dart' show AuthHttp;
import 'package:devlink/services/http/refresh_lock_io.dart';
import 'package:devlink/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  const message = 'Email sending is not available right now. Please try again later.';
  late AuthHttp previous;

  setUp(() {
    previous = AuthHttp.instance;
    AuthHttp.instance = AuthHttp(
      client: MockClient((_) async => http.Response(
          jsonEncode({'status': 503, 'errorCode': 'EMAIL_UNAVAILABLE', 'message': message}), 503)),
      lock: SingleProcessRefreshLock(),
      baseUrl: 'http://localhost:5133',
      clientHeader: 'web',
    );
  });
  tearDown(() => AuthHttp.instance = previous);

  testWidgets('when email is unavailable the app says so and never claims a code was sent', (tester) async {
    tester.view.physicalSize = const Size(1280, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.lightTheme, home: const ForgotPasswordPage(userType: 'Customer')));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextFormField).first, 'someone@example.test');
    await tester.tap(find.byType(FilledButton).first);
    await tester.pumpAndSettle();

    expect(find.text(message), findsOneWidget);
    expect(find.byType(ResetVerifyPage), findsNothing);
    expect(find.textContaining('We sent'), findsNothing);
  });
}
