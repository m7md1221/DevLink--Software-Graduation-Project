import 'package:devlink/data/project_templates.dart';
import 'package:devlink/pages/Customer/new_project_page.dart';
import 'package:devlink/services/project_service.dart';
import 'package:devlink/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Same limits and word list as the readiness check in ProjectService.
  final vague = RegExp(r'\b(nice|fast|modern|good|beautiful)\b', caseSensitive: false);

  test('every template passes the readiness rules in both languages', () {
    expect(projectTemplates.map((t) => t.id).toSet().length, projectTemplates.length);
    for (final template in projectTemplates) {
      for (final t in [template.en, template.ar]) {
        final where = '${template.id} "${t.name}"';
        expect(t.title.length, inInclusiveRange(10, 120), reason: where);
        expect(t.problem.length, inInclusiveRange(50, 2000), reason: where);
        expect(t.users.length, lessThanOrEqualTo(1000), reason: where);
        expect(t.criteria.length, inInclusiveRange(3, 20), reason: where);
        for (final c in t.criteria) {
          expect(c.length, inInclusiveRange(10, 300), reason: '$where: $c');
          expect(vague.hasMatch(c), isFalse, reason: '$where: $c');
        }
      }
      expect(template.ar.criteria.length, template.en.criteria.length, reason: template.id);
    }
  });

  Future<void> open(WidgetTester tester, {ProjectDraft? initial, int? projectId}) async {
    tester.view.physicalSize = const Size(1280, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: NewProjectPage(userId: 3, projectId: projectId, initial: initial),
    ));
  }

  final clinic = projectTemplates.first.en;

  testWidgets('a template fills the empty fields and its requirements', (tester) async {
    await open(tester);
    await tester.tap(find.text(clinic.name));
    await tester.pumpAndSettle();

    expect(find.text(clinic.title), findsOneWidget);
    expect(find.textContaining('Template added'), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    expect(find.text(clinic.problem), findsOneWidget);

    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    for (final c in clinic.criteria) {
      expect(find.text(c), findsOneWidget);
    }
    expect(find.byType(TextField), findsNWidgets(clinic.criteria.length));
  });

  testWidgets('a template never overwrites what the customer typed', (tester) async {
    await open(tester);
    await tester.enterText(find.byType(TextField).first, 'My own project title here');
    await tester.tap(find.text(clinic.name));
    await tester.pumpAndSettle();

    expect(find.text('My own project title here'), findsOneWidget);
    expect(find.text(clinic.title), findsNothing);
  });

  testWidgets('templates are not offered when editing a project', (tester) async {
    await open(
      tester,
      projectId: 9,
      initial: ProjectDraft(title: 'Existing project title', problemStatement: '', criteria: ['A requirement that exists']),
    );

    expect(find.text('Start from a template (optional)'), findsNothing);
  });

  testWidgets('screen readers hear each wizard field by its visible label', (tester) async {
    final handle = tester.ensureSemantics();
    await open(tester);
    await tester.pumpAndSettle();
    final title = tester.getSemantics(find.bySemanticsLabel('Project title'));
    expect(title.getSemanticsData().flagsCollection.isTextField, isTrue);

    await tester.tap(find.text(clinic.name));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    final problem = tester.getSemantics(find.bySemanticsLabel('What problem should this solve?'));
    expect(problem.getSemanticsData().flagsCollection.isTextField, isTrue);

    // A filled requirement keeps its number for screen readers, though its label is not shown.
    await tester.tap(find.text('Next'));
    await tester.pumpAndSettle();
    final first = tester.getSemantics(find.bySemanticsLabel(RegExp(r'^Requirement 1\b')));
    expect(first.getSemanticsData().flagsCollection.isTextField, isTrue);
    expect(first.getSemanticsData().value, clinic.criteria.first);
    handle.dispose();
  });
}
