import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pairnest/core/security/app_lock.dart';
import 'package:pairnest/core/theme/app_theme.dart';
import 'package:pairnest/core/theme/palettes.dart';
import 'package:pairnest/data/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeAuth implements Authenticator {
  bool answer = true;
  int asked = 0;

  @override
  Future<bool> isSupported() async => true;

  @override
  Future<bool> authenticate(String reason) async {
    asked++;
    return answer;
  }
}

void main() {
  late _FakeAuth auth;
  late DateTime now;
  late List<bool> secureCalls;

  setUp(() {
    auth = _FakeAuth();
    now = DateTime(2026, 12, 8, 9);
    secureCalls = [];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(secureChannel, (call) async {
      secureCalls.add(call.arguments as bool);
      return null;
    });
  });

  Future<ProviderContainer> pump(WidgetTester tester, {bool lockOn = false}) async {
    SharedPreferences.setMockInitialValues({if (lockOn) 'app_lock': true});
    final prefs = await SharedPreferences.getInstance();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [prefsProvider.overrideWithValue(prefs), authenticatorProvider.overrideWithValue(auth)],
        child: MaterialApp(
          theme: buildTheme(paletteById('sage'), brandFonts: false),
          builder: (context, child) => LockGate(clock: () => now, child: child!),
          home: const Scaffold(body: Text('Left to spend')),
        ),
      ),
    );
    await tester.pump();
    return ProviderScope.containerOf(tester.element(find.byType(LockGate)));
  }

  // A real phone steps through each state on the way out and back.
  Future<void> go(WidgetTester tester, List<AppLifecycleState> states) async {
    for (final state in states) {
      tester.binding.handleAppLifecycleStateChanged(state);
      await tester.pump();
    }
  }

  Future<void> background(WidgetTester tester, Duration away) async {
    await go(tester, const [AppLifecycleState.inactive, AppLifecycleState.hidden, AppLifecycleState.paused]);
    now = now.add(away);
    await go(tester, const [AppLifecycleState.hidden, AppLifecycleState.inactive, AppLifecycleState.resumed]);
  }

  bool shown(WidgetTester tester) =>
      find.text('Pairnest is locked').evaluate().isEmpty && find.text('Left to spend').hitTestable().evaluate().isNotEmpty;

  testWidgets('with the lock off, nothing asks for Face ID', (tester) async {
    await pump(tester);
    expect(shown(tester), isTrue);
    await background(tester, const Duration(minutes: 10));
    expect(shown(tester), isTrue);
    expect(auth.asked, 0);
  });

  testWidgets('with the lock on, the app opens locked and asks straight away', (tester) async {
    auth.answer = false;
    await pump(tester, lockOn: true);
    expect(auth.asked, 1);
    expect(find.text('Pairnest is locked'), findsOneWidget);
    expect(find.text('Left to spend').hitTestable(), findsNothing);

    // A failed or cancelled prompt leaves it locked; Unlock asks again.
    auth.answer = true;
    await tester.tap(find.text('Unlock'));
    await tester.pump();
    expect(auth.asked, 2);
    expect(shown(tester), isTrue);
  });

  testWidgets('a quick switch away stays unlocked; a long one locks again', (tester) async {
    await pump(tester, lockOn: true);
    expect(shown(tester), isTrue);

    await background(tester, const Duration(seconds: 20));
    expect(shown(tester), isTrue);
    expect(auth.asked, 1);

    auth.answer = false;
    await background(tester, const Duration(minutes: 2));
    expect(auth.asked, 2);
    expect(find.text('Pairnest is locked'), findsOneWidget);
  });

  testWidgets('the app switcher never sees balances, lock or not', (tester) async {
    await pump(tester);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    await tester.pump();
    expect(find.text('Left to spend').hitTestable(), findsNothing);
    expect(find.text('Pairnest is locked'), findsNothing, reason: 'a cover, not a lock');

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(shown(tester), isTrue);
  });

  testWidgets('turning the lock on needs Face ID first, and sets FLAG_SECURE on Android', (tester) async {
    final container = await pump(tester);
    expect(secureCalls, [false]);

    auth.answer = false;
    expect(await container.read(appLockEnabledProvider.notifier).set(true), isFalse);
    expect(container.read(appLockEnabledProvider), isFalse);

    auth.answer = true;
    expect(await container.read(appLockEnabledProvider.notifier).set(true), isTrue);
    await tester.pump();
    expect(container.read(appLockEnabledProvider), isTrue);
    expect(container.read(prefsProvider).getBool('app_lock'), isTrue);
    expect(secureCalls.last, isTrue);
  });
}
