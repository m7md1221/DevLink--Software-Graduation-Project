import 'dart:convert';

import 'package:devlink/services/auth_http.dart' show AuthHttp;
import 'package:devlink/services/http/refresh_lock_io.dart';
import 'package:devlink/theme/app_theme.dart';
import 'package:devlink/widgets/dl/scope_change_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late AuthHttp previous;
  final requests = <http.Request>[];
  late Map<String, dynamic> state;
  var reloads = 0;

  const criteria = [
    {'id': 11, 'order': 1, 'text': 'Staff can record stock from a phone.', 'status': 'Open'},
    {'id': 12, 'order': 2, 'text': 'A low-stock list shows what to order.', 'status': 'Accepted'},
  ];

  Map<String, dynamic> pending({bool mine = false}) => {
        'id': 5,
        'kind': 'Add',
        'status': 'Pending',
        'requestedByMe': mine,
        'requestedBy': 'programmer',
        'criterionOrder': null,
        'text': 'Staff can print the stock list as a PDF.',
        'oldText': null,
        'newAmount': 260,
        'extraDays': 4,
        'reason': 'The owner wants a printed copy.',
        'scopeVersion': null,
        'createdAt': '2026-12-04T10:00:00',
        'canDecide': !mine,
        'canWithdraw': mine,
      };

  setUp(() {
    previous = AuthHttp.instance;
    requests.clear();
    reloads = 0;
    state = {'scopeVersion': 1, 'canPropose': true, 'blockedReason': null, 'changes': <Map<String, dynamic>>[]};
    AuthHttp.instance = AuthHttp(
      client: MockClient((request) async {
        requests.add(request);
        if (request.method == 'POST' && request.url.path.endsWith('/changes')) {
          return http.Response(jsonEncode({'message': 'Your scope change was sent.', 'id': 5}), 200);
        }
        if (request.method == 'POST' && request.url.path.endsWith('/accept')) {
          state = {
            ...state,
            'scopeVersion': 2,
            'changes': [
              {...pending(), 'status': 'Accepted', 'scopeVersion': 2, 'canDecide': false},
            ],
          };
          return http.Response(jsonEncode({'message': 'Accepted. Scope version 2 now applies.', 'scopeVersion': 2}), 200);
        }
        return http.Response(jsonEncode(state), 200);
      }),
      lock: SingleProcessRefreshLock(),
      baseUrl: 'http://localhost:5133',
      clientHeader: 'web',
    );
  });

  tearDown(() => AuthHttp.instance = previous);

  Widget host() => MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: DLScopeChanges(engagementId: 7, criteria: criteria, onChanged: () => reloads++),
          ),
        ),
      );

  test('a change reads as what it does, with the new terms', () {
    final s = scopeChangeSummary(pending());
    expect(s.title, 'Add a requirement');
    expect(s.terms, 'New amount \$260 · 4 more days');
    expect(scopeChangeSummary({'kind': 'Remove', 'criterionOrder': 3}).title, 'Remove requirement 3');
    expect(scopeChangeSummary({'kind': 'Terms', 'extraDays': 1}).terms, '1 more day');
  });

  testWidgets('the other party accepts a pending change after confirming', (tester) async {
    state['changes'] = [pending()];
    state['canPropose'] = false;
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    expect(find.text('Agreed scope: version 1'), findsOneWidget);
    expect(find.text('Waiting for answer'), findsOneWidget);
    expect(find.text('Propose a change'), findsNothing);

    await tester.tap(find.text('Accept change'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Accept change').last);
    await tester.pumpAndSettle();

    expect(requests.any((r) => r.method == 'POST' && r.url.path == '/api/Engagements/7/changes/5/accept'), isTrue);
    expect(find.text('Agreed scope: version 2'), findsOneWidget);
    expect(find.text('Version 2'), findsOneWidget);
    expect(reloads, 1);
  });

  testWidgets('the author of a pending change can only withdraw it', (tester) async {
    state['changes'] = [pending(mine: true)];
    state['canPropose'] = false;
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();

    expect(find.text('Withdraw'), findsOneWidget);
    expect(find.text('Accept change'), findsNothing);
  });

  testWidgets('a proposal is checked before it is sent, and accepted requirements are not offered', (tester) async {
    tester.view.physicalSize = const Size(1280, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host());
    await tester.pumpAndSettle();
    expect(find.text('No changes so far. Work follows the scope agreed at the start.'), findsOneWidget);

    await tester.tap(find.text('Propose a change'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Send proposal'));
    await tester.pumpAndSettle();
    expect(find.text('Write the requirement in 10–300 characters.'), findsOneWidget);

    await tester.tap(find.text('Add a requirement'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Change a requirement').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Requirement'));
    await tester.pumpAndSettle();
    expect(find.text('1. Staff can record stock from a phone.'), findsWidgets);
    expect(find.text('2. A low-stock list shows what to order.'), findsNothing);
    await tester.tap(find.text('1. Staff can record stock from a phone.').last);
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'New wording'), 'Staff can record stock and expiry dates from a phone.');
    await tester.enterText(find.widgetWithText(TextField, 'Why is this change needed?'), 'Expiry dates matter for dairy.');
    await tester.tap(find.text('Send proposal'));
    await tester.pumpAndSettle();

    final sent = requests.lastWhere((r) => r.method == 'POST');
    expect(jsonDecode(sent.body), {
      'kind': 'Edit',
      'criterionId': 11,
      'text': 'Staff can record stock and expiry dates from a phone.',
      'reason': 'Expiry dates matter for dairy.',
    });
    expect(find.text('Propose a scope change'), findsNothing);
    expect(reloads, 1);
  });
}
