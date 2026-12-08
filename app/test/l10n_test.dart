import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pairnest/app.dart';
import 'package:pairnest/data/mock_repository.dart';
import 'package:pairnest/data/providers.dart';
import 'package:pairnest/l10n/l10n.dart';
import 'package:pairnest/router.dart';
import 'package:shared_preferences/shared_preferences.dart';

Map<String, dynamic> _arb(String locale) => jsonDecode(File('lib/l10n/app_$locale.arb').readAsStringSync()) as Map<String, dynamic>;

void main() {
  test('Filipino has every English message, with the same placeholders', () {
    final en = _arb('en'), fil = _arb('fil');
    final keys = en.keys.where((k) => !k.startsWith('@'));
    for (final k in keys) {
      expect(fil[k], isA<String>(), reason: '$k is missing in Filipino');
      for (final match in RegExp(r'\{(\w+)\}').allMatches(en[k] as String)) {
        expect(fil[k] as String, contains(match.group(0)), reason: '$k keeps ${match.group(0)}');
      }
    }
  });

  test('English and Filipino are both supported', () {
    expect(AppLocalizations.supportedLocales.map((l) => l.languageCode), containsAll(['en', 'fil']));
    expect(lookupAppLocalizations(const Locale('fil')).cancelGoalTitle('Japan Trip'), 'Kanselahin ang Japan Trip?');
  });

  testWidgets('a phone set to Filipino gets Add Expense in Filipino', (tester) async {
    SharedPreferences.setMockInitialValues({'onboarded': true, 'theme_chosen': true});
    final prefs = await SharedPreferences.getInstance();
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.localesTestValue = const [Locale('fil', 'PH')];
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
    Future<void> settle() async {
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    await settle();
    final container = ProviderScope.containerOf(tester.element(find.byType(PairnestApp)));
    final login = container.read(sessionProvider.notifier).recover(MockRepository.demoKey);
    await settle();
    await login;
    container.read(routerProvider).go('/add');
    await settle();

    expect(find.text('Magdagdag ng Gastos'), findsOneWidget);
    expect(find.text('Kahapon'), findsOneWidget);
    expect(find.text('Add Expense'), findsNothing);
  });
}
