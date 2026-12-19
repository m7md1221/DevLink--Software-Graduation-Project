import 'package:devlink/pages/admin/admin_verification_details_page.dart';
import 'package:devlink/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _hint = 'Waiting for the programmer to upload a certificate';

Future<void> _show(WidgetTester tester, Map<String, dynamic> programmer) async {
  tester.view.physicalSize = const Size(1280, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: AppTheme.lightTheme,
    home: AdminVerificationDetailsPage(programmer: {'userId': 7, 'nickname': 'Yousef Dev', ...programmer}),
  ));
  await tester.pump();
}

VoidCallback? _action(WidgetTester tester, String label) =>
    tester.widget<ElevatedButton>(find.ancestor(of: find.text(label), matching: find.byType(ElevatedButton))).onPressed;

void main() {
  testWidgets('without a certificate, verifying is disabled and the hint says why', (tester) async {
    await _show(tester, {'isVerified': false, 'hasCertificate': false});

    expect(_action(tester, 'Verify programmer'), isNull);
    expect(find.text(_hint), findsOneWidget);
  });

  testWidgets('with a certificate, the programmer can be verified', (tester) async {
    await _show(tester, {'isVerified': false, 'hasCertificate': true});

    expect(_action(tester, 'Verify programmer'), isNotNull);
    expect(find.text(_hint), findsNothing);
  });

  testWidgets('a verified programmer can always be unverified', (tester) async {
    await _show(tester, {'isVerified': true, 'hasCertificate': false});

    expect(_action(tester, 'UNVERIFY'), isNotNull);
    expect(find.text(_hint), findsNothing);
  });

  testWidgets('the rating comes from reviews, or New on DevLink before the first', (tester) async {
    await _show(tester, {'rating': 4.5, 'ratingCount': 2});
    expect(find.text('4.5 from 2 reviews'), findsOneWidget);

    await _show(tester, {'rating': null, 'ratingCount': 0});
    await tester.pump();
    expect(find.text('New on DevLink'), findsOneWidget);
    expect(find.textContaining('/ 5'), findsNothing);
  });
}
