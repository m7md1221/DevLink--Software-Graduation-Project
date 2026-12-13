import 'package:devlink/theme/motion.dart';
import 'package:devlink/widgets/motion/dl_motion.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:visibility_detector/visibility_detector.dart';

Widget _app(Widget child,
        {bool reduce = false, TextDirection direction = TextDirection.ltr}) =>
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(
            size: const Size(1280, 900), disableAnimations: reduce),
        child: Directionality(
            textDirection: direction,
            child: Scaffold(body: SingleChildScrollView(child: child))),
      ),
    );

void main() {
  setUp(() =>
      DLMotion.forceReduced = false); // these tests are about the motion itself
  tearDown(() => DLMotion.forceReduced = true);

  test('stagger grows by 50 ms per item and stops at 300 ms', () {
    expect(DLMotion.staggerFor(0), Duration.zero);
    expect(DLMotion.staggerFor(2), const Duration(milliseconds: 100));
    expect(DLMotion.staggerFor(40), DLMotion.maxStagger);
  });

  testWidgets('a reveal starts hidden and fades in once it is on screen',
      (tester) async {
    await tester.pumpWidget(_app(const DLReveal(child: Text('Revealed'))));
    final opacity = find.ancestor(
        of: find.text('Revealed'), matching: find.byType(Opacity));
    expect(tester.widget<Opacity>(opacity.first).opacity, 0);
    final before = tester.element(find.text('Revealed'));
    await tester.pump(); // visibility reported
    await tester.pump(const Duration(milliseconds: 16)); // the fade starts
    await tester.pump(const Duration(milliseconds: 100));
    expect(
        tester.widget<Opacity>(opacity.first).opacity, inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    // Finished: the wrappers and the detector are gone, the child is the same one.
    expect(opacity, findsNothing);
    expect(find.byType(VisibilityDetector), findsNothing);
    expect(tester.element(find.text('Revealed')), same(before));
  });

  testWidgets(
      'reduced motion: a reveal shows its child at once, with nothing wrapped around it',
      (tester) async {
    await tester.pumpWidget(
        _app(const DLReveal(child: Text('Revealed')), reduce: true));
    expect(find.text('Revealed'), findsOneWidget);
    expect(
        find.ancestor(
            of: find.text('Revealed'), matching: find.byType(Opacity)),
        findsNothing);
  });

  testWidgets('a counter counts up to the real number', (tester) async {
    await tester.pumpWidget(_app(const DLCountUp(value: 1234)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('1,234'), findsNothing); // still counting
    await tester.pumpAndSettle();
    expect(find.text('1,234'), findsOneWidget);
  });

  testWidgets('reduced motion: a counter shows the final number at once',
      (tester) async {
    await tester.pumpWidget(_app(const DLCountUp(value: 860), reduce: true));
    expect(find.text('860'), findsOneWidget);
  });

  testWidgets(
      'the marquee moves toward the line end, and the other way in Arabic',
      (tester) async {
    Future<double> shiftAfterASecond(TextDirection direction) async {
      await tester.pumpWidget(_app(
          DLMarquee(children: [for (var i = 0; i < 12; i++) Text('Item $i')]),
          direction: direction));
      await tester.pump(); // measured and visible
      await tester.pump();
      final before = tester.getTopLeft(find.text('Item 0').first).dx;
      await tester.pump(const Duration(seconds: 1));
      return tester.getTopLeft(find.text('Item 0').first).dx - before;
    }

    expect(await shiftAfterASecond(TextDirection.ltr), lessThan(0));
    expect(await shiftAfterASecond(TextDirection.rtl), greaterThan(0));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('reduced motion: the marquee is a still, wrapped list',
      (tester) async {
    await tester.pumpWidget(_app(
        const DLMarquee(children: [Text('Web'), Text('Mobile')]),
        reduce: true));
    expect(find.byType(Wrap), findsOneWidget);
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('hover lifts a card; reduced motion keeps it in place',
      (tester) async {
    for (final reduce in [false, true]) {
      await tester.pumpWidget(_app(
          const Center(
              child: DLHoverLift(
                  child:
                      SizedBox(width: 200, height: 100, child: Text('Card')))),
          reduce: reduce));
      final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
      await gesture.addPointer(location: Offset.zero);
      final before = tester.getTopLeft(find.text('Card')).dy;
      await gesture.moveTo(tester.getCenter(find.text('Card')));
      await tester.pumpAndSettle();
      final lifted = before - tester.getTopLeft(find.text('Card')).dy;
      expect(lifted, reduce ? 0 : greaterThan(0));
      await gesture.removePointer();
    }
  });
}
