import 'dart:convert';

import 'package:devlink/data/project_domains.dart';
import 'package:devlink/data/project_templates.dart';
import 'package:devlink/pages/Customer/new_project_page.dart';
import 'package:devlink/pages/Customer/search_users_page.dart';
import 'package:devlink/services/auth_http.dart' show AuthHttp;
import 'package:devlink/services/http/refresh_lock_io.dart';
import 'package:devlink/services/project_service.dart';
import 'package:devlink/theme/app_theme.dart';
import 'package:devlink/widgets/dl/specialties_editor.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late AuthHttp previous;
  final requested = <http.Request>[];

  setUp(() {
    previous = AuthHttp.instance;
    requested.clear();
    AuthHttp.instance = AuthHttp(
      client: MockClient((request) async {
        requested.add(request);
        final q = request.url.queryParameters;
        if (request.url.path.endsWith('/api/Posts/search')) {
          final projects = q['domain'] == 'Embedded'
              ? [
                  {'id': 30, 'title': 'Temperature alarm for the cold room', 'domain': 'Embedded', 'budgetMin': 250, 'budgetMax': 450, 'deadlineDays': 25}
                ]
              : [];
          final users = q['userType'] == 'Project'
              ? []
              : [
                  {'userId': 18, 'nickname': 'Hala Codes', 'userType': 'Programmer', 'specialty': 'Full-stack', 'domains': ['Web', 'Embedded'], 'hasImage': false}
                ];
          return http.Response(jsonEncode({'users': users, 'projects': projects}), 200);
        }
        if (request.url.path.endsWith('/api/Projects/readiness')) {
          return http.Response(jsonEncode({'readiness': {'ready': false, 'score': 0, 'blocking': [], 'warnings': []}, 'errors': {}}), 200);
        }
        return http.Response('{}', 200);
      }),
      lock: SingleProcessRefreshLock(),
      baseUrl: 'http://localhost:5133',
      clientHeader: 'web',
    );
  });

  tearDown(() => AuthHttp.instance = previous);

  test('every template suggests a known domain, and the templates cover more than one', () {
    for (final t in projectTemplates) {
      expect(domainById(t.domain), isNotNull, reason: t.id);
    }
    expect(projectTemplates.map((t) => t.domain).toSet(), containsAll(['Web', 'Mobile', 'Embedded']));
  });

  test('the specialty line does not repeat a domain the specialty already names', () {
    expect(specialtyLine('Web', ['Web', 'Embedded']), 'Web · Embedded');
    expect(specialtyLine('Flutter', ['Web', 'Mobile']), 'Flutter · Web · Mobile');
    expect(specialtyLine(null, ['Other']), 'Other');
  });

  test('a draft sends its domain, and none when the customer has not picked one', () {
    expect(ProjectDraft(domain: 'Mobile').toJson()['domain'], 'Mobile');
    expect(ProjectDraft().toJson()['domain'], isNull);
  });

  Future<void> openWizard(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1280, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.lightTheme, home: const NewProjectPage(userId: 3)));
    await tester.pumpAndSettle();
  }

  ChoiceChip chip(WidgetTester tester, String label) =>
      tester.widget<ChoiceChip>(find.ancestor(of: find.text(label), matching: find.byType(ChoiceChip)));

  testWidgets('a template picks its domain, and the customer can change it', (tester) async {
    await openWizard(tester);
    final cold = projectTemplates.firstWhere((t) => t.id == 'cold-room-alarm').en;
    await tester.tap(find.text(cold.name));
    await tester.pumpAndSettle();
    expect(chip(tester, 'Embedded').selected, isTrue);
    expect(find.text('Software on a device or hardware'), findsOneWidget);

    await tester.tap(find.text('Web'));
    await tester.pumpAndSettle();
    expect(chip(tester, 'Web').selected, isTrue);
    expect(chip(tester, 'Embedded').selected, isFalse);
  });

  testWidgets('a second template keeps the domain the customer already chose', (tester) async {
    await openWizard(tester);
    await tester.tap(find.text('Mobile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(projectTemplates.first.en.name));
    await tester.pumpAndSettle();
    expect(chip(tester, 'Mobile').selected, isTrue);
  });

  testWidgets('search by domain alone lists that domain\'s projects and programmers', (tester) async {
    tester.view.physicalSize = const Size(1280, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(theme: AppTheme.lightTheme, home: const SearchUsersPage(currentUserId: 3, currentUserType: 'Customer')));
    expect(find.text('Start typing to search, or pick a domain'), findsOneWidget);

    await tester.tap(find.text('Embedded'));
    await tester.pumpAndSettle();
    final urls = requested.map((r) => r.url).toList();
    expect(urls, everyElement(predicate<Uri>((u) => u.queryParameters['domain'] == 'Embedded')));
    expect(find.text('Temperature alarm for the cold room'), findsOneWidget);
    expect(find.text('Hala Codes'), findsOneWidget);
    expect(find.text('Full-stack · Web · Embedded'), findsOneWidget);
    expect(find.text('Projects (1)'), findsOneWidget);
  });

  testWidgets('specialties save in a fixed order and only after a change', (tester) async {
    List<String>? saved;
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: DLSpecialtiesEditor(initial: const ['Web'], save: (d) async {
          saved = d;
          return null;
        }),
      ),
    ));
    final button = find.widgetWithText(FilledButton, 'Save specialties');
    expect(tester.widget<FilledButton>(button).onPressed, isNull);

    await tester.tap(find.text('Embedded'));
    await tester.tap(find.text('Mobile'));
    await tester.pump();
    await tester.tap(button);
    await tester.pumpAndSettle();
    expect(saved, ['Web', 'Mobile', 'Embedded']);
    expect(tester.widget<FilledButton>(button).onPressed, isNull);
  });
}
