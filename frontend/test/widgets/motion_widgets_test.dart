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

  // ── D4: the rest of the app ──

  Widget list(int n) => DLEntranceScope(
        child: Builder(
            builder: (context) => Column(children: [
                  for (var i = 0; i < n; i++)
                    dlListItem(context, i, Text('Item $i')),
                ])),
      );

  int fading(WidgetTester tester) => find
      .byWidgetPredicate((w) => w is FadeTransition && w.opacity.value < 1)
      .evaluate()
      .length;

  testWidgets(
      'a list arriving shows its first eight items with a stagger, the rest at once',
      (tester) async {
    await tester.pumpWidget(_app(list(10)));
    await tester.pump(const Duration(milliseconds: 16));
    // Items 0 to 7 are still fading in; 8 and 9 are plain.
    expect(fading(tester), greaterThan(0));
    final fade9 = tester.widget<FadeTransition>(find
        .ancestor(
            of: find.text('Item 9'), matching: find.byType(FadeTransition))
        .first);
    expect(fade9.opacity.value, 1);
    await tester.pumpAndSettle();
    expect(fading(tester), 0);
  });

  testWidgets('an item rebuilt after its list arrived keeps its own state',
      (tester) async {
    Widget page(String label) => _app(DLEntranceScope(
        child: Builder(
            builder: (c) => dlListItem(
                c,
                0,
                Column(children: [
                  Text(label),
                  const TextField(key: ValueKey('f')),
                ])))));
    await tester.pumpWidget(page('First'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'typed');
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpWidget(page('Second')); // a rebuild long after the arrival
    expect(find.text('typed'), findsOneWidget);
  });

  testWidgets(
      'items built after the list has arrived do not replay the entrance',
      (tester) async {
    await tester.pumpWidget(_app(const DLEntranceScope(child: SizedBox())));
    await tester.pump(const Duration(seconds: 1)); // the arrival window is over
    await tester.pumpWidget(_app(DLEntranceScope(
        child: Builder(builder: (c) => dlListItem(c, 0, const Text('Late'))))));
    expect(fading(tester), 0);
  });

  testWidgets('a new round plays the entrance again', (tester) async {
    Widget scoped(int round) => _app(DLEntranceScope(
        round: round,
        child:
            Builder(builder: (c) => dlListItem(c, 0, Text('Round $round')))));
    await tester.pumpWidget(scoped(1));
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 1));
    await tester.pumpWidget(scoped(2));
    await tester.pump(const Duration(milliseconds: 16));
    expect(fading(tester), greaterThan(0));
    await tester.pumpAndSettle();
  });

  testWidgets(
      'the success mark grows in, then rests; reduced motion shows it at once',
      (tester) async {
    await tester.pumpWidget(_app(const DLSuccessMark()));
    await tester.pump(const Duration(milliseconds: 50));
    expect(tester.hasRunningAnimations, isTrue);
    await tester.pumpAndSettle();
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);

    await tester.pumpWidget(
        _app(const DLSuccessMark(key: ValueKey('r')), reduce: true));
    expect(tester.hasRunningAnimations, isFalse);
    expect(find.byIcon(Icons.check_rounded), findsOneWidget);
  });

  testWidgets('switching tabs fades the new tab in and keeps the old one alive',
      (tester) async {
    Widget tabs(int i) => _app(SizedBox(
        height: 200,
        child: DLFadeIndexedStack(
            index: i, children: const [Text('Tab A'), Text('Tab B')])));
    await tester.pumpWidget(tabs(0));
    await tester.pumpWidget(tabs(1));
    await tester.pump(const Duration(milliseconds: 50));
    final fade = tester.widget<FadeTransition>(find
        .descendant(
            of: find.byType(DLFadeIndexedStack),
            matching: find.byType(FadeTransition))
        .first);
    expect(fade.opacity.value, inExclusiveRange(0, 1));
    await tester.pumpAndSettle();
    expect(
        find.text('Tab A', skipOffstage: false), findsOneWidget); // still alive
  });
}
