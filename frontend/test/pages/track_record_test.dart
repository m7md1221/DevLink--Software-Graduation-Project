import 'package:devlink/theme/app_theme.dart';
import 'package:devlink/widgets/dl/dl_widgets.dart';
import 'package:devlink/widgets/dl/track_record_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const record = {'completed': 3, 'firstRound': 2, 'onTime': 3, 'onTimeOutOf': 3, 'requirementsAccepted': 11};

  test('labels read as counts, and a newcomer is "New on DevLink"', () {
    expect(trackRecordLabel(null), 'New on DevLink');
    expect(trackRecordLabel(const {'completed': 0}, compact: true), 'New');
    expect(trackRecordLabel(record), '3 done · 2 first round · 3/3 on time');
    expect(trackRecordLabel(record, compact: true), '3 done · 2 first round');
    expect(trackRecordLabel(const {'completed': 1, 'firstRound': 1, 'onTime': 0, 'onTimeOutOf': 0}), '1 done · 1 first round');
  });

  Widget host(Map<String, dynamic>? r) => MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(body: SingleChildScrollView(child: DLTrackRecord(record: r))),
      );

  testWidgets('the profile card lists each count', (tester) async {
    await tester.pumpWidget(host(record));

    expect(find.text('Track record'), findsOneWidget);
    expect(find.text('2 of 3'), findsOneWidget);
    expect(find.text('3 of 3'), findsOneWidget);
    expect(find.text('11'), findsOneWidget);
  });

  testWidgets('a long value wraps instead of squeezing the label on a phone', (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: AppTheme.lightTheme,
      home: Scaffold(
        body: Center(
          child: SizedBox(width: 290, child: DLSummaryRow('Track record', trackRecordLabel(record))),
        ),
      ),
    ));

    final label = tester.getSize(find.text('Track record'));
    // Before the fix the value took the whole row and the label was one glyph wide.
    expect(label.width, greaterThan(100));
  });

  testWidgets('a programmer without completed projects is shown as new', (tester) async {
    await tester.pumpWidget(host(null));

    expect(find.text('New on DevLink: no completed projects yet.'), findsOneWidget);
    expect(find.text('Accepted in the first round'), findsNothing);
  });
}
