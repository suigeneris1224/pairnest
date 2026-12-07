import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pairnest/core/motion/motion.dart';
import 'package:pairnest/core/theme/app_theme.dart';
import 'package:pairnest/core/theme/palettes.dart';
import 'package:pairnest/core/widgets/common.dart';
import 'package:pairnest/core/widgets/nest_ui.dart';

Widget _app(Widget child, {bool reducedMotion = false}) => MaterialApp(
  theme: buildTheme(sagePalette, googleFonts: false),
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: reducedMotion),
    child: Scaffold(body: Center(child: child)),
  ),
);

void main() {
  testWidgets('PillTabs reports taps and marks the picked tab as selected', (tester) async {
    var index = 0;
    await tester.pumpWidget(
      StatefulBuilder(
        builder: (context, setState) => _app(
          SizedBox(
            width: 300,
            child: PillTabs(labels: const ['Expense', 'Income'], index: index, onChanged: (i) => setState(() => index = i)),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Income'));
    await tester.pumpAndSettle();
    expect(index, 1);
    expect(tester.getSemantics(find.text('Income')), isSemantics(isButton: true, isSelected: true));
    expect(tester.getSemantics(find.text('Expense')), isSemantics(isButton: true, isSelected: false));
  });

  testWidgets('FadeSlideIn with animate: false shows its child at once', (tester) async {
    await tester.pumpWidget(_app(const FadeSlideIn(index: 3, animate: false, child: Text('row'))));
    final opacity = tester.widget<Opacity>(find.ancestor(of: find.text('row'), matching: find.byType(Opacity)));
    expect(opacity.opacity, 1);
  });

  testWidgets('FadeSlideIn fades in after its stagger delay', (tester) async {
    await tester.pumpWidget(_app(const FadeSlideIn(index: 2, child: Text('row'))));
    Opacity opacity() => tester.widget<Opacity>(find.ancestor(of: find.text('row'), matching: find.byType(Opacity)));
    expect(opacity().opacity, 0);
    await tester.pumpAndSettle();
    expect(opacity().opacity, 1);
  });

  testWidgets('AnimatedSwap replaces its child when the key changes', (tester) async {
    Widget swap(bool hidden) => _app(AnimatedSwap(swapKey: hidden, child: Text(hidden ? '₱••••' : '₱1,250')));
    await tester.pumpWidget(swap(false));
    await tester.pumpWidget(swap(true));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('₱1,250'), findsOneWidget, reason: 'still fading out');
    expect(find.text('₱••••'), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('₱1,250'), findsNothing);
  });

  testWidgets('Shake moves sideways on a new trigger and comes back to rest', (tester) async {
    Widget shake(int n) => _app(Shake(trigger: n, child: const Text('amount')));
    await tester.pumpWidget(shake(0));
    final rest = tester.getTopLeft(find.text('amount'));
    await tester.pumpWidget(shake(1));
    await tester.pump(const Duration(milliseconds: 40));
    expect(tester.getTopLeft(find.text('amount')), isNot(rest));
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(find.text('amount')), rest);
  });

  testWidgets('Shake stays still under reduced motion', (tester) async {
    Widget shake(int n) => _app(Shake(trigger: n, child: const Text('amount')), reducedMotion: true);
    await tester.pumpWidget(shake(0));
    final rest = tester.getTopLeft(find.text('amount'));
    await tester.pumpWidget(shake(1));
    await tester.pump(const Duration(milliseconds: 40));
    expect(tester.getTopLeft(find.text('amount')), rest);
  });

  testWidgets('SpendingDonut updates to new spending without errors', (tester) async {
    Widget donut(Map<String, double> spending) => _app(SizedBox(width: 360, child: SpendingDonut(spending: spending)));
    await tester.pumpWidget(donut(const {'food': 1000, 'transport': 500}));
    await tester.pumpAndSettle();
    await tester.pumpWidget(donut(const {'food': 1000, 'transport': 500, 'shopping': 750}));
    await tester.pump(const Duration(milliseconds: 150));
    await tester.pumpAndSettle();
    expect(find.text('₱2,250'), findsOneWidget);
    expect(find.text('Shopping'), findsOneWidget);
  });
}
