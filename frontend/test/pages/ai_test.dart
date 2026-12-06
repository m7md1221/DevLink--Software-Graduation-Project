import 'dart:ui' show CheckedState;

import 'package:devlink/services/ai_service.dart';
import 'package:devlink/theme/app_theme.dart';
import 'package:devlink/widgets/dl/ai_widgets.dart';
import 'package:devlink/widgets/dl/scope_change_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _coach = {
  'title': 'Booking site for a barber shop',
  'domain': 'Web',
  'criteria': [
    'A customer can book a time slot from a phone.',
    'The owner sees all bookings for the day on one screen.',
    'A customer gets a confirmation message after booking.',
  ],
  'vagueWords': [
    {'word': 'fast', 'why': 'Say how fast, for example under 3 seconds.'},
  ],
  'questions': ['Which days and hours do you take bookings?', 'Should customers be able to cancel?'],
  'estimate': {'budgetMin': 300, 'budgetMax': 550, 'days': 21, 'reason': 'A small booking site with one admin screen.'},
};

const _idea = 'Customers call me all day to book a haircut; I want them to book online.';

void main() {
  Future<void> open(WidgetTester tester, {required bool available, AiAnswer? answer, ValueChanged<ScopeCoachChoice>? onUse, List<String>? asked}) async {
    tester.view.physicalSize = const Size(1280, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: SingleChildScrollView(
          child: DLScopeCoach(
            onUse: onUse ?? (_) {},
            available: () async => available,
            ask: (idea, language) async {
              asked?.add(idea);
              return answer ?? const AiAnswer.unavailable();
            },
          ),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('without an AI key the coach is not shown at all', (tester) async {
    await open(tester, available: false);
    expect(find.byKey(const ValueKey('scope-coach')), findsNothing);
    expect(find.text('Scope Coach'), findsNothing);
  });

  testWidgets('a short idea is not sent', (tester) async {
    final asked = <String>[];
    await open(tester, available: true, asked: asked);
    await tester.enterText(find.byKey(const ValueKey('scope-coach-idea')), 'too short');
    await tester.tap(find.text('Suggest requirements'));
    await tester.pumpAndSettle();
    expect(asked, isEmpty);
    expect(find.text('Write at least 20 characters.'), findsOneWidget);
  });

  testWidgets('a suggestion is labelled, editable, and only the chosen parts are used', (tester) async {
    ScopeCoachChoice? used;
    await open(tester, available: true, answer: const AiAnswer.suggestion(_coach), onUse: (c) => used = c);
    await tester.enterText(find.byKey(const ValueKey('scope-coach-idea')), _idea);
    await tester.tap(find.text('Suggest requirements'));
    await tester.pumpAndSettle();

    expect(find.text('AI suggestion'), findsOneWidget);
    expect(find.text('Booking site for a barber shop'), findsOneWidget);
    expect(find.textContaining('“fast”'), findsOneWidget);
    expect(find.text('Should customers be able to cancel?'), findsOneWidget);
    expect(find.text('A small booking site with one admin screen.'), findsOneWidget);

    // Each suggested requirement and its checkbox have a name for screen readers.
    final handle = tester.ensureSemantics();
    expect(tester.getSemantics(find.bySemanticsLabel('Suggested requirement 2')).getSemanticsData().flagsCollection.isTextField, isTrue);
    expect(tester.getSemantics(find.bySemanticsLabel('Use suggested requirement 2')).getSemanticsData().flagsCollection.isChecked, CheckedState.isTrue);
    handle.dispose();

    // Edit the first requirement, drop the second, keep the estimate.
    await tester.enterText(find.text('A customer can book a time slot from a phone.'), 'A customer can book a 30-minute slot from a phone.');
    final boxes = find.byType(Checkbox);
    await tester.tap(boxes.at(3)); // title, domain, criterion 1, criterion 2, criterion 3, estimate
    await tester.pumpAndSettle();
    expect(used, isNull);

    await tester.tap(find.byKey(const ValueKey('scope-coach-use')));
    await tester.pumpAndSettle();
    expect(used!.idea, _idea);
    expect(used!.title, 'Booking site for a barber shop');
    expect(used!.criteria, ['A customer can book a 30-minute slot from a phone.', 'A customer gets a confirmation message after booking.']);
    expect(used!.budgetMin, 300);
    expect(used!.budgetMax, 550);
    expect(used!.days, 21);
    expect(used!.domain, 'Web');
    expect(find.text('Suggested domain'), findsOneWidget);
    expect(find.textContaining('nothing is saved until you submit'), findsOneWidget);
  });

  testWidgets('when the AI cannot answer the page stays calm and usable', (tester) async {
    await open(tester, available: true, answer: const AiAnswer.unavailable());
    await tester.enterText(find.byKey(const ValueKey('scope-coach-idea')), _idea);
    await tester.tap(find.text('Suggest requirements'));
    await tester.pumpAndSettle();

    expect(find.text('AI suggestion unavailable'), findsOneWidget);
    expect(find.textContaining('readiness check work as usual'), findsOneWidget);
    expect(find.byKey(const ValueKey('scope-coach-use')), findsNothing);
    expect(tester.takeException(), isNull);
  });

  Future<void> panel(WidgetTester tester, {required bool available, required AiAnswer answer, List<Map<String, dynamic>?>? answers}) async {
    tester.view.physicalSize = const Size(1280, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: DLAiPanel(
          title: 'AI pre-check',
          description: 'Advice only.',
          buttonLabel: 'Check my evidence',
          unavailableHint: 'You can still submit; the customer reviews each requirement as usual.',
          available: () async => available,
          ask: () async => answer,
          onAnswer: (s) => answers?.add(s),
          summary: (s) => Text(s['overall'] as String),
        ),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('the AI panel is hidden without a key', (tester) async {
    await panel(tester, available: false, answer: const AiAnswer.unavailable());
    expect(find.text('Check my evidence'), findsNothing);
  });

  testWidgets('the AI panel labels its answer and hands it to the page', (tester) async {
    final answers = <Map<String, dynamic>?>[];
    await panel(tester, available: true, answer: const AiAnswer.suggestion({'overall': 'Two of three are clear.', 'items': []}), answers: answers);
    await tester.tap(find.text('Check my evidence'));
    await tester.pumpAndSettle();
    expect(find.text('AI suggestion'), findsOneWidget);
    expect(find.text('Advisory only. You decide.'), findsOneWidget);
    expect(find.text('Two of three are clear.'), findsOneWidget);
    expect(find.text('Check again'), findsOneWidget);
    expect(answers.single?['overall'], 'Two of three are clear.');
  });

  testWidgets('when the AI panel gets no answer it says so calmly and passes nothing on', (tester) async {
    final answers = <Map<String, dynamic>?>[];
    await panel(tester, available: true, answer: const AiAnswer.unavailable('A delivery can be checked only before it is sent.'), answers: answers);
    await tester.tap(find.text('Check my evidence'));
    await tester.pumpAndSettle();
    expect(find.text('A delivery can be checked only before it is sent.'), findsOneWidget);
    expect(find.textContaining('customer reviews each requirement'), findsOneWidget);
    expect(answers.single, isNull);
  });

  testWidgets('verdicts and summaries read clearly', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: const Scaffold(
        body: Column(children: [
          DLAiVerdict(verdict: 'supported', reason: 'The link shows the booking form.'),
          DLAiVerdict(verdict: 'weak', reason: 'Say where the owner sees the bookings.'),
          DLAiVerdict(verdict: 'missing', reason: 'Add a link or steps.'),
          DLAiCriterionSummary(summary: 'Customers can book from a phone.', howToCheck: 'Open the link on your phone.'),
        ]),
      ),
    ));
    expect(find.text('Evidence supports it'), findsOneWidget);
    expect(find.text('Evidence is weak'), findsOneWidget);
    expect(find.text('Evidence is missing'), findsOneWidget);
    expect(find.textContaining('Open the link on your phone.'), findsOneWidget);
    expect(find.text('AI suggestion'), findsOneWidget);
  });

  testWidgets('screen readers hear the idea field by its own label', (tester) async {
    final handle = tester.ensureSemantics();
    await open(tester, available: true);
    final field = tester.getSemantics(find.bySemanticsLabel('Your idea'));
    expect(field.getSemanticsData().flagsCollection.isTextField, isTrue);
    expect(find.bySemanticsLabel('Scope Coach'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('an AI draft fills the scope change form, which the person still sends', (tester) async {
    tester.view.physicalSize = const Size(1280, 1600);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final ideas = <String>[];
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: ScopeChangeDialog(
          engagementId: 7,
          criteria: const [
            {'id': 11, 'order': 1, 'text': 'Staff can record stock from a phone.', 'status': 'Open'},
            {'id': 12, 'order': 2, 'text': 'A low-stock list shows what to order.', 'status': 'Accepted'},
          ],
          aiAvailable: () async => true,
          aiDraft: (idea) async {
            ideas.add(idea);
            return const AiAnswer.suggestion({
              'kind': 'Edit',
              'criterionId': 11,
              'criterionOrder': 1,
              'text': 'Staff can record stock and expiry dates from a phone.',
              'reason': 'Expiry dates matter for dairy products.',
              'extraDays': 2,
              'newAmount': 230,
              'impact': 'About two more days and 30 USD more.',
            });
          },
        ),
      ),
    ));
    await tester.pumpAndSettle();

    await tester.enterText(find.byKey(const ValueKey('change-idea')), 'we also need expiry dates for the dairy');
    await tester.tap(find.text('Draft with AI'));
    await tester.pumpAndSettle();

    expect(ideas, ['we also need expiry dates for the dairy']);
    expect(find.text('AI suggestion'), findsOneWidget);
    expect(find.text('About two more days and 30 USD more.'), findsOneWidget);
    expect(find.text('Change a requirement'), findsOneWidget);
    expect(find.text('1. Staff can record stock from a phone.'), findsOneWidget);
    expect(find.text('Staff can record stock and expiry dates from a phone.'), findsOneWidget);
    expect(find.text('Expiry dates matter for dairy products.'), findsOneWidget);
    expect(find.text('230'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('Send proposal'), findsOneWidget);
  });

  testWidgets('without an AI key the scope change form is unchanged', (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ScopeChangeDialog(engagementId: 7, criteria: const [], aiAvailable: () async => false),
      ),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Draft with AI'), findsNothing);
    expect(find.text('Send proposal'), findsOneWidget);
  });

  testWidgets('the mediation brief shows both sides and options, and nothing to click', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: const Scaffold(
        body: SingleChildScrollView(
          child: DLAiMediationBrief(brief: {
            'summary': 'Both rounds were used on the low-stock list.',
            'points': [
              {'criterionId': 12, 'order': 2, 'customerView': 'Some items are missing.', 'programmerView': 'The list follows each minimum.', 'gap': 'Which minimum applies.'},
            ],
            'options': ['Agree the minimum and allow one final fix.', 'Waive the requirement.'],
          }),
        ),
      ),
    ));
    expect(find.text('Both rounds were used on the low-stock list.'), findsOneWidget);
    expect(find.textContaining('Some items are missing.'), findsOneWidget);
    expect(find.textContaining('Which minimum applies.'), findsOneWidget);
    expect(find.text('Waive the requirement.'), findsOneWidget);
    expect(find.byType(ButtonStyleButton), findsNothing);
  });
}
