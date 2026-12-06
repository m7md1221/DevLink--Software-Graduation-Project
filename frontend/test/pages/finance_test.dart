import 'package:devlink/services/project_service.dart' show ProjectResponse;
import 'package:devlink/theme/app_theme.dart';
import 'package:devlink/widgets/dl/finance_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _overview() => {
      'note': paymentNote,
      'engagements': 6,
      'withoutAmount': 1,
      'active': {'count': 3, 'value': 1500},
      'completed': {'count': 2, 'value': 700.5},
      'cancelled': {'count': 1, 'value': 999},
      'averageAgreed': 550.13,
      'averageCompleted': 350.25,
      'byDomain': [
        {'domain': 'Web', 'active': {'count': 2, 'value': 1200}, 'completed': {'count': 1, 'value': 400}, 'average': 533.33},
        {'domain': 'Mobile', 'active': {'count': 1, 'value': 300}, 'completed': {'count': 1, 'value': 300.5}, 'average': 300.25},
        {'domain': 'Embedded', 'active': {'count': 0, 'value': 0}, 'completed': {'count': 0, 'value': 0}, 'average': null},
        {'domain': 'Other', 'active': {'count': 0, 'value': 0}, 'completed': {'count': 0, 'value': 0}, 'average': null},
      ],
      'byMonth': [
        for (var m = 1; m <= 12; m++) {'month': '2026-${m.toString().padLeft(2, '0')}', 'started': m == 12 ? 4 : 0, 'value': m == 12 ? 2200.5 : 0},
      ],
    };

void main() {
  Widget host(Widget child) => MaterialApp(theme: AppTheme.lightTheme, home: Scaffold(body: SingleChildScrollView(child: child)));

  test('amounts are written with separators and only the cents they have', () {
    expect(formatMoney(1200), '\$1,200');
    expect(formatMoney(300.5), '\$300.50');
    expect(formatMoney(1234567.89), '\$1,234,567.89');
    expect(formatMoney(null), '—');
    expect(compactMoney(800), '\$800');
    expect(compactMoney(1200), '\$1.2k');
    expect(compactMoney(15000), '\$15k');
    expect(niceStep(2210.5), 1000);
    expect(niceStep(1460), 500);
    expect(niceStep(90), 25);
    expect(monthLabel('2026-03'), 'Mar 2026');
    expect(monthLabel('2026-03', year: false), 'Mar');
  });

  testWidgets('a member sees their own totals and that payments happen between the parties', (tester) async {
    await tester.pumpWidget(host(DLMyTotals(
      load: () async => const ProjectResponse(200, {
        'note': paymentNote,
        'active': {'count': 1, 'value': 250},
        'completed': {'count': 2, 'value': 800},
        'averageCompleted': 400,
      }),
    )));
    await tester.pumpAndSettle();

    expect(find.text('Your agreed amounts'), findsOneWidget);
    expect(find.text('Active work (1)'), findsOneWidget);
    expect(find.text('\$250'), findsOneWidget);
    expect(find.text('Completed (2)'), findsOneWidget);
    expect(find.text('\$800'), findsOneWidget);
    expect(find.text('\$400'), findsOneWidget);
    expect(find.text(paymentNote), findsOneWidget);
  });

  testWidgets('the totals card stays hidden when it cannot load', (tester) async {
    await tester.pumpWidget(host(DLMyTotals(load: () async => const ProjectResponse(403, {'message': 'No'}))));
    await tester.pumpAndSettle();
    expect(find.text('Your agreed amounts'), findsNothing);
  });

  testWidgets('admins see totals by state, a domain table and the months as a table on request', (tester) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(host(DLFinanceOverview(data: _overview())));
    await tester.pumpAndSettle();

    expect(find.text(paymentNote), findsOneWidget);
    expect(find.text('\$1,500'), findsOneWidget);
    expect(find.text('3 engagements'), findsOneWidget);
    expect(find.text('\$700.50'), findsOneWidget);
    expect(find.text('Completed: \$350.25'), findsOneWidget);
    expect(find.text('1 engagement has no agreed amount and is counted without one.'), findsOneWidget);
    expect(find.text('\$1,200 (2)'), findsOneWidget);
    expect(find.text('Embedded'), findsOneWidget);

    expect(find.text('Dec 2026'), findsNothing);
    await tester.tap(find.text('Show as table'));
    await tester.pumpAndSettle();
    expect(find.text('Dec 2026'), findsOneWidget);
    expect(find.text('\$2,200.50'), findsOneWidget);
    expect(find.text('Show as chart'), findsOneWidget);
  });
}
