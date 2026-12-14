import 'package:devlink/theme/motion.dart';
import 'package:devlink/widgets/motion/dl_feedback.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app(Widget child, {TextDirection direction = TextDirection.ltr}) =>
    MaterialApp(
      builder: (context, child) => Directionality(
        textDirection: direction,
        child: DLScaffoldMessenger(child: child!),
      ),
      home: Scaffold(body: Center(child: child)),
    );

/// Rebuilds [build] with a new value each time [bump] is called.
class _Host extends StatefulWidget {
  final Widget Function(int value) build;
  const _Host(this.build, {super.key});
  @override
  State<_Host> createState() => _HostState();
}

class _HostState extends State<_Host> {
  int value = 1;
  void set(int v) => setState(() => value = v);
  @override
  Widget build(BuildContext context) => widget.build(value);
}

double _opacityAbove(WidgetTester tester, Finder f) {
  final o = find.ancestor(of: f, matching: find.byType(Opacity));
  return o.evaluate().isEmpty ? 1 : tester.widget<Opacity>(o.first).opacity;
}

Offset _shiftAbove(WidgetTester tester, Finder f) {
  // The sum of every shift above [f]; a scale adds none.
  var shift = Offset.zero;
  for (final t in tester.widgetList<Transform>(
      find.ancestor(of: f, matching: find.byType(Transform)))) {
    shift += Offset(
        t.transform.getTranslation().x, t.transform.getTranslation().y);
  }
  return shift;
}

void main() {
  group('with motion', () {
    setUp(() => DLMotion.forceReduced = false);
    tearDown(() => DLMotion.forceReduced = true);

    testWidgets(
        'a plain SnackBar is shown as a toast that slides up and fades in',
        (tester) async {
      await tester.pumpWidget(_app(Builder(
        builder: (context) => TextButton(
          onPressed: () => ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Saved'))),
          child: const Text('Go'),
        ),
      )));
      await tester.tap(find.text('Go'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(find.byType(DLToast), findsOneWidget);
      final text = find.text('Saved');
      expect(_opacityAbove(tester, text), inExclusiveRange(0, 1));
      expect(_shiftAbove(tester, text).dy, greaterThan(0));
      await tester.pump(DLMotion.base);
      expect(_opacityAbove(tester, text), 1);
      expect(_shiftAbove(tester, text).dy, 0);
    });

    testWidgets('a SnackBar with an action keeps Material\'s own look',
        (tester) async {
      await tester.pumpWidget(_app(Builder(
        builder: (context) => TextButton(
          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(SnackBar(
              content: const Text('Removed'),
              action: SnackBarAction(label: 'Undo', onPressed: () {}))),
          child: const Text('Go'),
        ),
      )));
      await tester.tap(find.text('Go'));
      await tester.pumpAndSettle();
      expect(find.text('Removed'), findsOneWidget);
      expect(find.byType(DLToast), findsNothing);
    });

    testWidgets('a count shows its first value at once and rolls to a new one',
        (tester) async {
      final key = GlobalKey<_HostState>();
      await tester.pumpWidget(_app(_Host(
          key: key,
          (v) => DLAnimatedCount(value: v, format: (n) => '$n/9 accepted'))));
      expect(find.text('1/9 accepted'), findsOneWidget);
      key.currentState!.set(9);
      await tester.pump();
      await tester.pump(DLMotion.slow ~/ 3);
      expect(find.text('9/9 accepted'), findsNothing); // still rolling
      expect(find.bySemanticsLabel('9/9 accepted'),
          findsOneWidget); // readers get the final text
      await tester.pumpAndSettle();
      expect(find.text('9/9 accepted'), findsOneWidget);
    });

    testWidgets('a bump pops only on the changes it is asked to',
        (tester) async {
      final key = GlobalKey<_HostState>();
      await tester.pumpWidget(_app(_Host(
          key: key,
          (v) => DLBump(
              value: v,
              when: (_, now) => now == 3,
              ring: true,
              child: const Text('Chip')))));
      Finder scale() => find.ancestor(
          of: find.text('Chip'), matching: find.byType(Transform));
      expect(scale(), findsNothing); // nothing on the first build
      key.currentState!.set(2);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 60));
      expect(scale(), findsNothing); // not a change it was asked about
      key.currentState!.set(3);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 80));
      expect(scale(), findsOneWidget);
      await tester.pumpAndSettle();
      expect(scale(), findsNothing);
    });

    testWidgets('a new message slides in from its own side, mirrored in Arabic',
        (tester) async {
      for (final (dir, mine, sign) in [
        (TextDirection.ltr, true, 1.0),
        (TextDirection.ltr, false, -1.0),
        (TextDirection.rtl, true, -1.0),
      ]) {
        await tester.pumpWidget(_app(
            DLMessageIn(
                key: UniqueKey(), fromEnd: mine, child: const Text('Hi')),
            direction: dir));
        await tester.pump(const Duration(milliseconds: 40));
        expect(_shiftAbove(tester, find.text('Hi')).dx.sign, sign,
            reason: '$dir mine=$mine');
        await tester.pumpAndSettle();
        expect(_opacityAbove(tester, find.text('Hi')), 1);
      }
    });

    testWidgets('a message already in the thread does not animate',
        (tester) async {
      await tester
          .pumpWidget(_app(const DLMessageIn(play: false, child: Text('Old'))));
      expect(_opacityAbove(tester, find.text('Old')), 1);
      expect(_shiftAbove(tester, find.text('Old')), Offset.zero);
    });

    testWidgets('the celebration bursts, then closes by itself',
        (tester) async {
      await tester.pumpWidget(_app(Builder(
        builder: (context) => TextButton(
          onPressed: () => showDLCelebration(context,
              title: 'Engagement completed',
              message: 'Every requirement is accepted.'),
          child: const Text('Go'),
        ),
      )));
      await tester.tap(find.text('Go'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(find.text('Engagement completed'), findsOneWidget);
      expect(
          find.descendant(
              of: find.byType(DLCelebration),
              matching: find.byType(CustomPaint)),
          findsWidgets);
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();
      expect(find.text('Engagement completed'), findsNothing);
    });
  });

  testWidgets('toast text keeps the light toast colour, not the page text colour',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(
          snackBarTheme: const SnackBarThemeData(
              behavior: SnackBarBehavior.floating,
              backgroundColor: Colors.black,
              contentTextStyle: TextStyle(color: Colors.white))),
      builder: (context, child) => DLScaffoldMessenger(child: child!),
      home: Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () => ScaffoldMessenger.of(context)
                .showSnackBar(const SnackBar(content: Text('Review sent'))),
            child: const Text('Go'),
          ),
        ),
      ),
    ));
    await tester.tap(find.text('Go'));
    await tester.pump();
    final style =
        DefaultTextStyle.of(tester.element(find.text('Review sent'))).style;
    expect(style.color, Colors.white);
  });

  group('with motion reduced', () {
    testWidgets('the toast appears in place', (tester) async {
      await tester.pumpWidget(_app(Builder(
        builder: (context) => TextButton(
          onPressed: () => ScaffoldMessenger.of(context)
              .showSnackBar(const SnackBar(content: Text('Saved'))),
          child: const Text('Go'),
        ),
      )));
      await tester.tap(find.text('Go'));
      await tester.pump();
      expect(_opacityAbove(tester, find.text('Saved')), 1);
      expect(_shiftAbove(tester, find.text('Saved')), Offset.zero);
    });

    testWidgets('counts change at once and bumps do not move', (tester) async {
      final key = GlobalKey<_HostState>();
      await tester.pumpWidget(_app(_Host(
          key: key,
          (v) => DLBump(
              value: v,
              child: DLAnimatedCount(value: v, format: (n) => '$n new')))));
      key.currentState!.set(5);
      await tester.pump();
      expect(find.text('5 new'), findsOneWidget);
      expect(
          find.ancestor(
              of: find.text('5 new'), matching: find.byType(Transform)),
          findsNothing);
    });

    testWidgets('new messages are shown at once', (tester) async {
      await tester.pumpWidget(
          _app(const DLMessageIn(fromEnd: true, child: Text('Hi'))));
      expect(_opacityAbove(tester, find.text('Hi')), 1);
      expect(_shiftAbove(tester, find.text('Hi')), Offset.zero);
    });

    testWidgets('the celebration has no burst and still closes',
        (tester) async {
      await tester.pumpWidget(_app(Builder(
        builder: (context) => TextButton(
          onPressed: () => showDLCelebration(context,
              title: 'Done', message: 'All accepted.'),
          child: const Text('Go'),
        ),
      )));
      await tester.tap(find.text('Go'));
      await tester.pump();
      expect(find.text('Done'), findsOneWidget);
      expect(
          find.descendant(
              of: find.byType(DLCelebration),
              matching: find.byWidgetPredicate(
                  (w) => w is CustomPaint && w.painter != null)),
          findsNothing);
      await tester.pump(const Duration(milliseconds: 3300));
      await tester.pump();
      expect(find.text('Done'), findsNothing);
    });
  });
}
