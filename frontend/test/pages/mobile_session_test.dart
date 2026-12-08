// P17: the Android app's session (refresh token in the body, kept in secure storage) and its platform switches.
import 'dart:async';
import 'dart:convert';

import 'package:devlink/pages/Common/app_start_page.dart' show openAsOnlyRoute;
import 'package:devlink/services/auth_http.dart' show AuthHttp, RefreshOutcome;
import 'package:devlink/services/file_pick.dart';
import 'package:devlink/services/http/refresh_lock_io.dart';
import 'package:devlink/services/http/token_store_base.dart';
import 'package:devlink/services/private_document.dart';
import 'package:devlink/widgets/google_sign_in_button.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final requests = <http.Request>[];
  late MemoryRefreshTokenStore store;

  AuthHttp client(String header, Future<http.Response> Function(http.Request) handler) => AuthHttp(
        client: MockClient((r) async {
          requests.add(r);
          return handler(r);
        }),
        lock: SingleProcessRefreshLock(),
        baseUrl: 'http://10.0.2.2:5133',
        clientHeader: header,
        tokenStore: store,
      );

  setUp(() {
    requests.clear();
    store = MemoryRefreshTokenStore();
  });

  test('a mobile sign-in keeps the refresh token in secure storage and names it at logout', () async {
    final auth = client('mobile', (_) async => http.Response('{}', 404));
    auth.setSessionFromJson({'accessToken': 'at-1', 'refreshToken': 'rt-1'});
    await Future<void>.delayed(Duration.zero);

    expect(store.token, 'rt-1');
    expect(jsonDecode(auth.logoutBody), {'refreshToken': 'rt-1'});
  });

  test('refresh sends the stored token in the body and keeps the rotated one', () async {
    store.token = 'rt-old';
    final auth = client('mobile', (_) async => http.Response(jsonEncode({'accessToken': 'at-2', 'refreshToken': 'rt-new'}), 200));

    final result = await auth.refresh();
    await Future<void>.delayed(Duration.zero);

    expect(result.ok, isTrue);
    final sent = requests.single;
    expect(sent.url.path, '/api/Auth/session/refresh');
    expect(sent.headers['X-DevLink-Client'], 'mobile');
    expect(jsonDecode(sent.body), {'refreshToken': 'rt-old'});
    expect(auth.accessToken, 'at-2');
    expect(store.token, 'rt-new');
  });

  test('a refresh is not done until the rotated token is saved, so the next launch never sends a dead one', () async {
    final saved = Completer<void>();
    final slow = _SlowStore(saved.future)..token = 'rt-1';
    final auth = AuthHttp(
      client: MockClient((_) async => http.Response(jsonEncode({'accessToken': 'at-2', 'refreshToken': 'rt-2'}), 200)),
      lock: SingleProcessRefreshLock(),
      baseUrl: 'http://10.0.2.2:5133',
      clientHeader: 'mobile',
      tokenStore: slow,
    );
    var done = false;
    final pending = auth.refresh().then((r) {
      done = true;
      return r;
    });
    await Future<void>.delayed(const Duration(milliseconds: 20));
    expect(done, isFalse);

    saved.complete();
    expect((await pending).outcome, RefreshOutcome.refreshed);
    expect(slow.token, 'rt-2');
  });

  test('with nothing stored the app does not call the server and asks for a sign-in', () async {
    final auth = client('mobile', (_) async => http.Response('{}', 200));
    final result = await auth.refresh();
    expect(result.outcome, RefreshOutcome.ended);
    expect(requests, isEmpty);
  });

  test('an ended session deletes the stored token', () async {
    store.token = 'rt-reused';
    final auth = client('mobile', (_) async => http.Response(jsonEncode({'errorCode': 'SESSION_REVOKED'}), 401));
    final result = await auth.refresh();
    await Future<void>.delayed(Duration.zero);
    expect(result.outcome, RefreshOutcome.ended);
    expect(store.token, isNull);
  });

  test('the web app never keeps a refresh token: the cookie holds it', () async {
    final auth = client('web', (_) async => http.Response(jsonEncode({'accessToken': 'at-3'}), 200));
    auth.setSessionFromJson({'accessToken': 'at-1', 'refreshToken': 'rt-ignored'});
    await auth.refresh();
    await Future<void>.delayed(Duration.zero);
    expect(store.token, isNull);
    expect(requests.single.body, '{}');
    expect(auth.logoutBody, '{}');
  });

  test('a downloaded file keeps its own name and never a path', () {
    expect(fileNameFromDisposition('attachment; filename="cv.pdf"'), 'cv.pdf');
    expect(fileNameFromDisposition("attachment; filename=x.pdf; filename*=UTF-8''Sara%20CV.pdf"), 'Sara CV.pdf');
    expect(fileNameFromDisposition('attachment; filename="../../etc/passwd"'), 'passwd');
    expect(fileNameFromDisposition(null), isNull);
    expect(fileNameFromDisposition('inline'), isNull);
  });

  test('on Android the app uses the system file picker and hides Google sign-in', () {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    try {
      expect(usesSystemFilePicker, isTrue);
      expect(googleSignInAvailable, isFalse);
    } finally {
      debugDefaultTargetPlatformOverride = null;
    }
  });

  testWidgets('after sign-in the back button cannot return to the welcome or sign-in page', (tester) async {
    await tester.pumpWidget(MaterialApp(home: Builder(
      builder: (welcome) => TextButton(
        onPressed: () => Navigator.of(welcome).push(MaterialPageRoute(
          builder: (signIn) => TextButton(
            onPressed: () => openAsOnlyRoute(signIn, const Text('home')),
            child: const Text('sign in'),
          ),
        )),
        child: const Text('welcome'),
      ),
    )));
    await tester.tap(find.text('welcome'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('sign in'));
    await tester.pumpAndSettle();

    expect(find.text('home'), findsOneWidget);
    expect(Navigator.of(tester.element(find.text('home'))).canPop(), isFalse);
  });
}

/// Secure storage that takes a while to save, as on a busy phone.
class _SlowStore extends MemoryRefreshTokenStore {
  final Future<void> _saved;
  _SlowStore(this._saved);

  @override
  Future<void> write(String? value) async {
    await _saved;
    token = value;
  }
}
