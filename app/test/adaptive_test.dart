import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pairnest/app.dart';
import 'package:pairnest/core/theme/app_theme.dart';
import 'package:pairnest/core/theme/palettes.dart';
import 'package:pairnest/core/widgets/common.dart';
import 'package:pairnest/data/mock_repository.dart';
import 'package:pairnest/data/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _settle(WidgetTester t) async {
  for (var i = 0; i < 20; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// Signs in to the demo couple on a phone-sized screen.
Future<void> _launch(WidgetTester tester) async {
  SharedPreferences.setMockInitialValues({'onboarded': true, 'theme_chosen': true});
  final prefs = await SharedPreferences.getInstance();
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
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
  final c = ProviderScope.containerOf(tester.element(find.byType(PairnestApp)));
  final login = c.read(sessionProvider.notifier).recover(MockRepository.demoKey);
  await _settle(tester);
  await login;
}

/// A button that opens [pickDate].
Widget _picker() => MaterialApp(
  theme: buildTheme(paletteById('sage'), brandFonts: false),
  home: Scaffold(
    body: Builder(
      builder: (context) => TextButton(
        onPressed: () => pickDate(context, initial: DateTime(2026, 6, 15), first: DateTime(2020), last: DateTime(2030)),
        child: const Text('Pick'),
      ),
    ),
  ),
);

void main() {
  tearDown(() => debugDefaultTargetPlatformOverride = null);

  testWidgets('iOS: pushed screens are Cupertino pages you can swipe back from', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await _launch(tester);
    await tester.tap(find.text('Us').last);
    await _settle(tester);
    await tester.tap(find.text('Money Talks').last);
    await _settle(tester);

    final route = ModalRoute.of(tester.element(find.text('Weekly Conversation')))!;
    expect(route, isA<CupertinoRouteTransitionMixin>());

    // Drag from the left edge: back on the Us menu.
    await tester.dragFrom(const Offset(2, 400), const Offset(300, 0));
    await _settle(tester);
    expect(find.text('Weekly Conversation'), findsNothing);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('Android: pushed screens are Material pages with predictive back', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await _launch(tester);
    await tester.tap(find.text('Us').last);
    await _settle(tester);
    await tester.tap(find.text('Money Talks').last);
    await _settle(tester);

    final route = ModalRoute.of(tester.element(find.text('Weekly Conversation')))!;
    expect(route, isA<MaterialRouteTransitionMixin>());
    final theme = Theme.of(tester.element(find.text('Weekly Conversation')));
    expect(theme.pageTransitionsTheme.builders[TargetPlatform.android], isA<PredictiveBackPageTransitionsBuilder>());
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('Add Expense opens as a full-screen modal with a close button', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await _launch(tester);
    await tester.tap(find.text('Add Expense').first);
    await _settle(tester);
    expect(find.byTooltip('Close'), findsWidgets);
    expect(find.byTooltip('Back'), findsNothing);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('iOS date picker is the wheel; Android is the calendar', (tester) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    await tester.pumpWidget(_picker());
    await tester.tap(find.text('Pick'));
    await tester.pumpAndSettle();
    expect(find.byType(CupertinoDatePicker), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();

    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await tester.pumpWidget(_picker());
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pick'));
    await tester.pumpAndSettle();
    expect(find.byType(DatePickerDialog), findsOneWidget);
    expect(find.byType(CupertinoDatePicker), findsNothing);
    debugDefaultTargetPlatformOverride = null;
  });

  testWidgets('tab titles start large and shrink once the list scrolls under them', (tester) async {
    await _launch(tester);
    await tester.tap(find.text('Goals').last);
    await _settle(tester);

    double size() => tester
        .widget<DefaultTextStyle>(find.ancestor(of: find.text('Our Goals'), matching: find.byType(DefaultTextStyle)).first)
        .style
        .fontSize!;
    final large = size();
    await tester.drag(find.byType(ListView).first, const Offset(0, -200));
    await _settle(tester);
    expect(size(), lessThan(large));

    await tester.drag(find.byType(ListView).first, const Offset(0, 400));
    await _settle(tester);
    expect(size(), large);
  });
}
