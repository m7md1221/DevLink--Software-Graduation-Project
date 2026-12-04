import 'dart:convert';

import 'package:devlink/services/auth_http.dart' show AuthHttp;
import 'package:devlink/services/http/refresh_lock_io.dart';
import 'package:devlink/theme/app_theme.dart';
import 'package:devlink/widgets/dl/portfolio_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  Widget host(Widget child) => MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(body: SingleChildScrollView(child: child)),
      );

  final entry = {
    'engagementId': 2,
    'projectTitle': 'Online ordering for a falafel shop',
    'completedAt': '2026-11-30T12:00:00',
    'criteriaMet': 6,
    'criteriaTotal': 6,
    'note': 'Built the menu and the order flow.',
    'requirements': ['One', 'Two', 'Three', 'Four', 'Five', 'Six'],
  };

  testWidgets('entries show the title, note and accepted requirements, capped with a count', (tester) async {
    await tester.pumpWidget(host(DLPortfolio(entries: [entry])));

    expect(find.text('Verified portfolio'), findsOneWidget);
    expect(find.text('Online ordering for a falafel shop'), findsOneWidget);
    expect(find.text('Verified on DevLink'), findsOneWidget);
    expect(find.text('Built the menu and the order flow.'), findsOneWidget);
    expect(find.text('Four'), findsOneWidget);
    expect(find.text('Five'), findsNothing);
    expect(find.text('and 2 more'), findsOneWidget);
  });

  testWidgets('no entries means no section', (tester) async {
    await tester.pumpWidget(host(const DLPortfolio(entries: [])));
    expect(find.text('Verified portfolio'), findsNothing);
  });

  group('the opt-in on a completed engagement', () {
    late AuthHttp previous;
    final requests = <http.Request>[];

    setUp(() {
      previous = AuthHttp.instance;
      requests.clear();
      AuthHttp.instance = AuthHttp(
        client: MockClient((request) async {
          requests.add(request);
          return http.Response(jsonEncode({'message': request.method == 'PUT' ? 'Shown on your profile.' : 'Removed from your profile.'}), 200);
        }),
        lock: SingleProcessRefreshLock(),
        baseUrl: 'http://localhost:5133',
        clientHeader: 'web',
      );
    });

    tearDown(() => AuthHttp.instance = previous);

    testWidgets('listing sends the note, and a listed project can be removed', (tester) async {
      var changes = 0;
      await tester.pumpWidget(host(DLPortfolioToggle(engagementId: 2, state: const {'listed': false}, onChanged: () => changes++)));
      expect(find.text('Remove from profile'), findsNothing);

      await tester.enterText(find.byType(TextField), '  Built the order flow.  ');
      await tester.tap(find.text('Show on my profile'));
      await tester.pumpAndSettle();
      expect(requests.single.method, 'PUT');
      expect(requests.single.url.path, '/api/Engagements/2/portfolio');
      expect(jsonDecode(requests.single.body), {'note': 'Built the order flow.'});
      expect(changes, 1);

      await tester.pumpWidget(host(DLPortfolioToggle(
          key: const ValueKey('listed'), engagementId: 2, state: const {'listed': true, 'note': 'Built the order flow.'}, onChanged: () => changes++)));
      expect(find.text('On your profile'), findsOneWidget);
      await tester.tap(find.text('Remove from profile'));
      await tester.pumpAndSettle();
      expect(requests.last.method, 'DELETE');
      expect(changes, 2);
    });

    testWidgets('when the customer hid the project the programmer sees why and cannot list it', (tester) async {
      await tester.pumpWidget(host(DLPortfolioToggle(
          engagementId: 2, state: const {'role': 'programmer', 'listed': false, 'hiddenByCustomer': true}, onChanged: () {})));
      expect(find.textContaining('The customer chose to keep this project off portfolios'), findsOneWidget);
      expect(find.text('Show on my profile'), findsNothing);
      expect(find.byType(TextField), findsNothing);
    });

    testWidgets('the customer hides a project and can allow it again', (tester) async {
      var changes = 0;
      await tester.pumpWidget(host(DLCustomerPortfolioChoice(
          engagementId: 2, state: const {'role': 'customer', 'listed': true, 'hiddenByCustomer': false}, onChanged: () => changes++)));
      expect(find.text('The programmer shows this project in their portfolio.'), findsOneWidget);
      expect(find.textContaining('Your name, the amount and your messages are never shown'), findsOneWidget);

      await tester.tap(find.text('Hide from portfolio'));
      await tester.pumpAndSettle();
      expect(requests.single.method, 'PUT');
      expect(requests.single.url.path, '/api/Engagements/2/portfolio/hidden');
      expect(changes, 1);

      await tester.pumpWidget(host(DLCustomerPortfolioChoice(
          key: const ValueKey('hidden'), engagementId: 2, state: const {'role': 'customer', 'listed': true, 'hiddenByCustomer': true}, onChanged: () => changes++)));
      expect(find.text('Hidden'), findsOneWidget);
      await tester.tap(find.text('Allow in portfolio'));
      await tester.pumpAndSettle();
      expect(requests.last.method, 'DELETE');
      expect(requests.last.url.path, '/api/Engagements/2/portfolio/hidden');
      expect(changes, 2);
    });
  });
}
