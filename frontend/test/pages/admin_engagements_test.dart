import 'package:devlink/pages/admin/admin_engagements_page.dart';
import 'package:devlink/services/project_service.dart' show ProjectResponse;
import 'package:devlink/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('admins see engagements that ran out of rounds and can open one', (tester) async {
    final opened = <int>[];
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: AdminEngagementsPage(
        load: () async => const ProjectResponse(200, {
          'engagements': [
            {'id': 3, 'projectTitle': 'Price list page for a car wash', 'status': 'Active', 'customerName': 'Lina', 'programmerName': 'Omar', 'revisionsUsed': 2, 'maxRevisions': 2, 'cancellationPending': false},
            {'id': 9, 'projectTitle': 'Stock app', 'status': 'Delivered', 'customerName': 'Sami', 'programmerName': 'Rana', 'revisionsUsed': 0, 'maxRevisions': 2, 'cancellationPending': true},
          ],
        }),
        onOpen: (_, id) => opened.add(id),
      ),
    ));
    await tester.pumpAndSettle();

    expect(find.text('Price list page for a car wash'), findsOneWidget);
    expect(find.text('Lina and Omar'), findsOneWidget);
    expect(find.text('Both revision rounds used'), findsOneWidget);
    expect(find.text('Cancellation requested'), findsOneWidget);
    // Screen readers hear one button per engagement, not separate texts and a checkbox.
    final handle = tester.ensureSemantics();
    expect(tester.getSemantics(find.text('Price list page for a car wash')), isSemantics(isButton: true, label: 'Price list page for a car wash\nLina and Omar\nBoth revision rounds used'));
    expect(find.bySemanticsLabel('Both revision rounds used'), findsNothing);
    handle.dispose();
    await tester.tap(find.text('Price list page for a car wash'));
    expect(opened, [3]);
  });

  testWidgets('an empty list and a failed load are explained', (tester) async {
    await tester.pumpWidget(MaterialApp(home: AdminEngagementsPage(load: () async => const ProjectResponse(200, {'engagements': []}))));
    await tester.pumpAndSettle();
    expect(find.text('Nothing needs you right now'), findsOneWidget);

    await tester.pumpWidget(MaterialApp(home: AdminEngagementsPage(key: UniqueKey(), load: () async => const ProjectResponse(0, {}))));
    await tester.pumpAndSettle();
    expect(find.text('Try again'), findsOneWidget);
  });
}
