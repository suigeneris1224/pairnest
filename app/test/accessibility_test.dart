import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pairnest/app.dart';
import 'package:pairnest/core/format.dart';
import 'package:pairnest/data/mock_repository.dart';
import 'package:pairnest/data/providers.dart';
import 'package:pairnest/router.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _screens = ['/home', '/add', '/goals', '/home/wallets', '/activity'];

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Signs in to the demo nest at [textScale] and opens [route].
Future<void> _open(WidgetTester tester, String route, {double textScale = 1}) async {
  SharedPreferences.setMockInitialValues({'onboarded': true, 'theme_chosen': true});
  final prefs = await SharedPreferences.getInstance();
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(prefs),
        useBrandFontsProvider.overrideWithValue(false),
        repositoryProvider.overrideWithValue(MockRepository(latency: Duration.zero)),
      ],
      child: const PairnestApp(),
    ),
  );
  await _settle(tester);
  final container = ProviderScope.containerOf(tester.element(find.byType(PairnestApp)));
  final login = container.read(sessionProvider.notifier).recover(MockRepository.demoKey);
  await _settle(tester);
  await login;
  container.read(routerProvider).go(route);
  await _settle(tester);
}

/// Every Row or Column that ran out of room, by the widgets around it.
List<String> _overflows(WidgetTester tester) {
  final found = <String>[];
  void visit(Element e) {
    final ro = e.renderObject;
    if (e is RenderObjectElement && ro is RenderFlex && ro.toStringShort().contains('OVERFLOWING')) {
      found.add(e.debugGetCreatorChain(12));
    }
    e.visitChildren(visit);
  }

  tester.binding.rootElement!.visitChildren(visit);
  return found;
}

void main() {
  group('large text', () {
    for (final scale in [1.3, 2.0]) {
      for (final route in _screens) {
        testWidgets('$route fits at ${(scale * 100).round()}% text', (tester) async {
          final errors = <String>[];
          final old = FlutterError.onError;
          FlutterError.onError = (d) => errors.add(d.exceptionAsString());
          addTearDown(() => FlutterError.onError = old);

          await _open(tester, route, textScale: scale);
          // Scroll the page so lower content is laid out too.
          final list = find.byType(Scrollable);
          for (var i = 0; i < 5 && list.evaluate().isNotEmpty; i++) {
            await tester.drag(list.first, const Offset(0, -500), warnIfMissed: false);
            await tester.pump(const Duration(milliseconds: 200));
          }

          FlutterError.onError = old;
          expect(_overflows(tester), isEmpty);
          expect(errors.where((e) => e.contains('overflowed')), isEmpty);
        });
      }
    }
  });

  group('guidelines', () {
    for (final route in _screens) {
      testWidgets('$route: contrast, tap targets and labels', (tester) async {
        final handle = tester.ensureSemantics();
        await _open(tester, route);
        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
        handle.dispose();
      });
    }
  });

  group('screen readers', () {
    test('amounts are spoken as pesos', () {
      expect(spokenPeso(12500), '12,500 pesos');
      expect(spokenPeso(1), '1 peso');
      expect(spokenPeso(-300), 'minus 300 pesos');
    });

    testWidgets('goals read their progress, the chart reads its numbers, the birds are skipped', (tester) async {
      final handle = tester.ensureSemantics();
      await _open(tester, '/home');
      expect(find.bySemanticsLabel(RegExp(r'Spending chart, [\d,]+ pesos, [^,]+ \d+ percent')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('Pairnest birds')), findsNothing);

      await _open(tester, '/goals');
      expect(find.bySemanticsLabel(RegExp(r', (\d+ percent saved|reached), [\d,]+ pesos? of [\d,]+ pesos')), findsWidgets);
      handle.dispose();
    });
  });
}
