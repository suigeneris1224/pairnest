import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:pairnest/app.dart';
import 'package:pairnest/core/analytics.dart';
import 'package:pairnest/core/format.dart';
import 'package:pairnest/core/widgets/categories.dart';
import 'package:pairnest/core/widgets/common.dart';
import 'package:pairnest/core/widgets/member_avatar.dart';
import 'package:pairnest/core/widgets/nest_ui.dart';
import 'package:pairnest/core/mascot/mascot.dart';
import 'package:pairnest/core/pref_keys.dart';
import 'package:pairnest/features/expense/add_transaction_screen.dart';
import 'package:pairnest/features/settle/settle_screen.dart';
import 'package:pairnest/core/theme/app_icons.dart';
import 'package:pairnest/core/theme/palettes.dart';
import 'package:pairnest/data/mock_repository.dart';
import 'package:pairnest/data/models.dart';
import 'package:pairnest/data/payday_schedule.dart';
import 'package:pairnest/data/providers.dart';
import 'package:pairnest/router.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RecordingAnalytics implements Analytics {
  final events = <AnalyticsEvent>[];

  @override
  void log(AnalyticsEvent event) => events.add(event);
}

Future<ProviderContainer> _pumpApp(
  WidgetTester tester,
  Map<String, Object> prefs, {
  bool reducedMotion = false,
  MockRepository? repo,
  List<Override> overrides = const [],
}) async {
  SharedPreferences.setMockInitialValues(prefs);
  if (reducedMotion) {
    tester.platformDispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(tester.platformDispatcher.clearAccessibilityFeaturesTestValue);
  }
  final instance = await SharedPreferences.getInstance();
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        prefsProvider.overrideWithValue(instance),
        useBrandFontsProvider.overrideWithValue(false),
        repositoryProvider.overrideWithValue(repo ?? MockRepository(latency: Duration.zero)),
        ...overrides,
      ],
      child: const PairnestApp(),
    ),
  );
  await _settle(tester);
  return ProviderScope.containerOf(tester.element(find.byType(PairnestApp)));
}

Future<ProviderContainer> _signedIn(WidgetTester tester, {MockRepository? repo, List<Override> overrides = const []}) async {
  final container = await _pumpApp(tester, {'onboarded': true, 'theme_chosen': true}, repo: repo, overrides: overrides);
  // Timers only fire while the fake clock is pumped, so pump before awaiting.
  final login = container.read(sessionProvider.notifier).recover(MockRepository.demoKey);
  await _settle(tester);
  await login;
  return container;
}

/// pumpAndSettle never settles while a spinner is animating.
/// The Add Expense form's list (TextFields have Scrollables of their own).
final _addForm = find.ancestor(of: find.text('Title'), matching: find.byType(Scrollable)).first;

Future<void> _settle(WidgetTester tester) async {
  for (var i = 0; i < 20; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  testWidgets('welcome → explore the demo nest → home dashboard', (tester) async {
    await _pumpApp(tester, {});

    expect(find.text('Better money,\nhappier together.'), findsOneWidget);
    expect(find.text('Email'), findsNothing);
    await tester.ensureVisible(find.text('Explore the demo nest'));
    await tester.pump();
    await tester.tap(find.text('Explore the demo nest'));
    await _settle(tester);

    // An existing nest already has its theme: straight to Home.

    expect(find.text('Alex & Sam'), findsOneWidget);
    expect(find.text('Left to spend'), findsOneWidget);
    // Balance = ₱32,000 budget − ₱17,780 seeded spending.
    expect(find.text('₱14,220'), findsOneWidget);
    expect(find.text("This Month's Spending"), findsOneWidget);
  });

  testWidgets('choosing a palette re-themes the app', (tester) async {
    final container = await _pumpApp(tester, {'onboarded': true, 'theme_chosen': true});
    expect(container.read(themeProvider).id, 'sage');

    final select = container.read(themeProvider.notifier).select('midnight');
    await _settle(tester);
    await select;

    final theme = Theme.of(tester.element(find.byType(Scaffold).first));
    expect(theme.brightness, Brightness.dark);
    expect(theme.extension<PairnestPalette>()!.id, 'midnight');
  });

  testWidgets('bottom navigation reaches every tab', (tester) async {
    final container = await _pumpApp(tester, {'onboarded': true, 'theme_chosen': true});
    // Timers only fire while the fake clock is pumped, so pump before awaiting.
    final login = container.read(sessionProvider.notifier).recover(MockRepository.demoKey);
    await _settle(tester);
    await login;

    for (final (tab, title) in [('Activity', 'Money in'), ('Goals', 'Japan Trip'), ('Feelings', 'Our Feelings'), ('Us', 'Money Talks')]) {
      await tester.tap(find.text(tab).last);
      await _settle(tester);
      expect(find.text(title), findsWidgets, reason: tab);
    }
  });

  testWidgets('every sub-screen renders without layout errors', (tester) async {
    final container = await _pumpApp(tester, {'onboarded': true, 'theme_chosen': true});
    final login = container.read(sessionProvider.notifier).recover(MockRepository.demoKey);
    await _settle(tester);
    await login;

    final router = container.read(routerProvider);
    for (final (route, title) in [
      ('/home/budgets', 'Budgets'),
      ('/home/settle', 'Settle Up'),
      ('/add', 'Add Expense'),
      ('/add?type=income', 'Add Income'),
      ('/feelings/check-in', 'How are you feeling today?'),
      ('/us/talks', 'Weekly Conversation'),
      ('/us/planner', 'Date & Life Planner'),
      ('/us/personalize', 'Choose your theme'),
    ]) {
      router.go(route);
      await _settle(tester);
      expect(find.text(title), findsWidgets, reason: route);
    }

    // Tabs inside sub-screens.
    router.go('/us/planner');
    await _settle(tester);
    await tester.tap(find.text('Calendar'));
    await _settle(tester);
    router.go('/feelings');
    await _settle(tester);
    for (final tab in ['Both', 'Trends']) {
      await tester.tap(find.text(tab));
      await _settle(tester);
    }
    router.go('/us/personalize');
    await _settle(tester);
    await tester.tap(find.text('Settings'));
    await _settle(tester);
    await tester.scrollUntilVisible(find.text('Remove this phone'), 200, scrollable: find.byType(Scrollable).last);
    expect(find.text('Remove this phone'), findsOneWidget);
  });

  testWidgets('reduced motion shows final values without waiting for animations', (tester) async {
    final container = await _pumpApp(tester, {'onboarded': true, 'theme_chosen': true}, reducedMotion: true);
    final login = container.read(sessionProvider.notifier).recover(MockRepository.demoKey);
    await _settle(tester);
    await login;

    // A couple of frames is enough: count-ups, fills and entrances are instant.
    container.read(routerProvider).go('/home/budgets');
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('₱32,000'), findsWidgets);
  });

  testWidgets('eye toggle hides and reveals the balance', (tester) async {
    final container = await _pumpApp(tester, {'onboarded': true, 'theme_chosen': true});
    final login = container.read(sessionProvider.notifier).recover(MockRepository.demoKey);
    await _settle(tester);
    await login;

    expect(find.text('₱14,220'), findsOneWidget);
    await tester.tap(find.byTooltip('Hide amounts'));
    await _settle(tester);
    expect(find.text('₱14,220'), findsNothing);
    expect(find.text('₱ ••••••'), findsOneWidget);
    expect(container.read(hideAmountsProvider), isTrue);

    await tester.tap(find.byTooltip('Show amounts'));
    await _settle(tester);
    expect(find.text('₱14,220'), findsOneWidget);
  });

  testWidgets('bell shows the partner feed and clears the dot', (tester) async {
    final container = await _pumpApp(tester, {'onboarded': true, 'theme_chosen': true});
    final login = container.read(sessionProvider.notifier).recover(MockRepository.demoKey);
    await _settle(tester);
    await login;

    expect(container.read(hasUnseenFeedProvider), isTrue);
    await tester.tap(find.byTooltip('Notifications'));
    await _settle(tester);
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Sam saved toward Japan Trip'), findsOneWidget);
    expect(container.read(hasUnseenFeedProvider), isFalse);
  });

  testWidgets('a brand-new nest shows friendly empty states', (tester) async {
    final container = await _signedIn(tester, repo: MockRepository(latency: Duration.zero, seed: false));
    final router = container.read(routerProvider);

    await tester.scrollUntilVisible(find.textContaining('Nothing coming up'), 300, scrollable: find.byType(Scrollable).first);
    for (final (route, text) in [
      ('/activity', 'No transactions this month'),
      ('/goals', 'Dream something together'),
      ('/feelings', 'How are you feeling?'),
      ('/us/planner', 'Plan your next date'),
      ('/home/budgets', 'No budget for this month yet'),
    ]) {
      router.go(route);
      await _settle(tester);
      expect(find.text(text), findsOneWidget, reason: route);
    }
    expect(find.textContaining('Add rent, subscriptions'), findsOneWidget);
  });

  testWidgets('tapping a transaction edits it in place', (tester) async {
    final container = await _signedIn(tester);
    container.read(routerProvider).go('/activity');
    await _settle(tester);

    await tester.tap(find.text('Groceries'));
    await _settle(tester);
    expect(find.text('Edit Expense'), findsOneWidget);
    expect(find.widgetWithText(TextField, '1,250'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, '1,250'), '1300');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await _settle(tester);
    expect(find.text('Edit Expense'), findsNothing);
    expect(find.text('- ₱1,300'), findsOneWidget);
    expect(find.text('- ₱1,250'), findsNothing);
  });

  testWidgets('swipe deletes a transaction and Undo brings it back', (tester) async {
    final container = await _signedIn(tester);
    container.read(routerProvider).go('/activity');
    await _settle(tester);

    await tester.drag(find.text('Groceries'), const Offset(-600, 0));
    await _settle(tester);
    expect(find.text('Groceries'), findsNothing);
    expect(find.text('"Groceries" deleted'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await _settle(tester);
    expect(find.text('Groceries'), findsOneWidget);
  });

  testWidgets('switching months keeps the last list on screen until the next one loads', (tester) async {
    final container = await _signedIn(tester, repo: MockRepository(latency: const Duration(milliseconds: 300)));
    container.read(routerProvider).go('/activity');
    await _settle(tester);
    expect(find.text('Groceries'), findsOneWidget);

    await tester.tap(find.byTooltip('Previous month'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Groceries'), findsOneWidget, reason: 'the last month stays, dimmed, while loading');
    expect(find.byType(SkeletonList), findsNothing);

    await _settle(tester);
    expect(find.text('Groceries'), findsNothing);
    expect(find.text('No transactions this month'), findsOneWidget);
  });

  testWidgets('Save shows a spinner while the expense is saving', (tester) async {
    final container = await _signedIn(tester, repo: MockRepository(latency: const Duration(milliseconds: 300)));
    container.read(routerProvider).push('/add');
    await _settle(tester);

    await tester.enterText(find.byType(TextField).first, '250');
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.descendant(of: find.byType(FilledButton), matching: find.byType(CircularProgressIndicator)), findsOneWidget);

    await _settle(tester);
    expect(find.byType(AddTransactionScreen), findsNothing);
    expect(find.text('Expense saved'), findsOneWidget);
    // Let Home's refetches (300ms each) finish before the test ends.
    await _settle(tester);
  });

  testWidgets('a due bill on Home can be marked paid', (tester) async {
    final repo = MockRepository(latency: Duration.zero);
    await _signedIn(tester, repo: repo);
    // Mock futures only resolve while the fake clock is pumped.
    Future<T> resolve<T>(Future<T> f) async {
      await _settle(tester);
      return f;
    }

    final rent = (await resolve(repo.bills())).firstWhere((b) => b.title == 'Rent');

    await tester.ensureVisible(find.text('Rent'));
    await _settle(tester);
    expect(find.text('Due in 3 days'), findsOneWidget);
    await tester.tap(find.text('Rent'));
    await _settle(tester);
    expect(find.text('Mark Rent as paid?'), findsOneWidget);

    await tester.tap(find.text('Paid ₱15,000'));
    await _settle(tester);
    expect(find.textContaining('Rent paid'), findsOneWidget);

    final paid = (await resolve(repo.bills())).firstWhere((b) => b.id == rent.id);
    expect(paid.nextDueOn.month, (rent.nextDueOn.month % 12) + 1);
    final txns = await resolve(repo.transactions(month: DateTime.now()));
    expect(txns.where((t) => t.title == 'Rent' && t.amount == 15000), hasLength(1));
  });

  testWidgets('settling up from the Home nudge evens the balance, and Undo restores it', (tester) async {
    await _signedIn(tester);

    expect(find.text('Sam owes you ₱415'), findsOneWidget);
    await tester.tap(find.text('Sam owes you ₱415'));
    await _settle(tester);
    expect(find.text('Sam owes you'), findsOneWidget);
    expect(find.text('₱415'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Settle up'));
    await _settle(tester);
    await tester.tap(find.text('Record ₱415'));
    await _settle(tester);
    expect(find.text("You're all even"), findsOneWidget);
    expect(find.text('Sam paid you'), findsOneWidget);
    expect(find.text('Settled up · ₱415'), findsOneWidget);

    await tester.tap(find.text('Undo'));
    await _settle(tester);
    expect(find.text('₱415'), findsOneWidget);
    expect(find.text('Sam paid you'), findsNothing);
  });

  testWidgets('an expense paid by the partner moves the balance by half', (tester) async {
    final repo = MockRepository(latency: Duration.zero);
    final container = await _signedIn(tester, repo: repo);
    container.read(routerProvider).push('/add');
    await _settle(tester);

    await tester.enterText(find.byType(TextField).first, '1000');
    await tester.scrollUntilVisible(find.text('Paid by'), 150, scrollable: _addForm);
    await _settle(tester);
    await tester.tap(find.text('Sam'));
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await _settle(tester);

    // Sam's split total goes 5,400 → 6,400 against Alex's 6,230.
    final balance = repo.balance();
    await _settle(tester);
    final owes = (await balance).owes!;
    expect([owes.from.name, owes.amount], ['Alex', 85]);
    expect(find.text('You owe Sam ₱85'), findsOneWidget);
  });

  testWidgets('settle up waits for the partner to join', (tester) async {
    final repo = MockRepository(latency: Duration.zero, seed: false);
    Future<T> resolve<T>(Future<T> f) async {
      await _settle(tester);
      return f;
    }

    final container = await _pumpApp(tester, {'onboarded': true, 'theme_chosen': true}, repo: repo);
    final session = container.read(sessionProvider.notifier);
    await resolve(session.start('Alex', const OnboardingProfile()));
    container.read(pendingRecoveryKeyProvider.notifier).saved();
    await resolve(session.createNest());

    container.read(routerProvider).go('/home/settle');
    await _settle(tester);
    expect(find.text('Invite your partner to start splitting'), findsOneWidget);
  });

  testWidgets('Home is a Pairnest wallet card, and Transfer saves without spending', (tester) async {
    final repo = MockRepository(latency: Duration.zero);
    final container = await _signedIn(tester, repo: repo);
    Future<T> resolve<T>(Future<T> f) async {
      await _settle(tester);
      return f;
    }

    expect(find.text('ALEX & SAM'), findsOneWidget);
    expect(find.text('Pairnest Card'), findsOneWidget);
    expect(find.text('pairnest'), findsNothing);
    expect(find.text('Left to spend'), findsOneWidget);
    expect(find.text('₱14,220'), findsWidgets);
    final japanBefore = (await resolve(repo.goals())).firstWhere((g) => g.name == 'Japan Trip').saved;

    await tester.tap(find.text('Transfer'));
    await _settle(tester);
    expect(find.text('Transfer to a goal'), findsOneWidget);
    await tester.tap(find.text('Japan Trip').last);
    await tester.tap(find.widgetWithText(ChoiceChip, '₱1,000'));
    await _settle(tester);
    await tester.tap(find.text('Transfer ₱1,000 to Japan Trip'));
    await _settle(tester);

    expect(find.text('₱1,000 moved to Japan Trip'), findsOneWidget);
    expect(find.text('₱14,220'), findsWidgets, reason: 'savings are not spending');
    expect(find.text('₱1,000 saved toward goals this month'), findsOneWidget);
    expect((await resolve(repo.goals())).firstWhere((g) => g.name == 'Japan Trip').saved, japanBefore + 1000);

    await tester.tap(find.text('Undo'));
    await _settle(tester);
    expect(find.textContaining('saved toward goals'), findsNothing);
    expect((await resolve(repo.goals())).firstWhere((g) => g.name == 'Japan Trip').saved, japanBefore);

    // Transfer again, then delete it from Activity.
    await resolve(repo.contribute(1, 2500));
    container.read(routerProvider).go('/activity');
    invalidateMoneyIn(container);
    await _settle(tester);
    expect(find.text('Transfer to Japan Trip'), findsOneWidget);
    expect(find.text('→ ₱2,500'), findsOneWidget);
    await tester.drag(find.text('Transfer to Japan Trip'), const Offset(-600, 0));
    await _settle(tester);
    expect(find.text('Transfer to Japan Trip'), findsNothing);
    expect((await resolve(repo.goals())).firstWhere((g) => g.id == 1).saved, japanBefore);
  });

  testWidgets('a bill due tomorrow is a reminder on Home and in the bell, and paying it can be undone', (tester) async {
    final repo = MockRepository(latency: Duration.zero);
    final container = await _signedIn(tester, repo: repo);
    Future<T> resolve<T>(Future<T> f) async {
      await _settle(tester);
      return f;
    }

    // Demo bills are 3+ days away: no reminder yet.
    expect(find.text('Mark paid'), findsNothing);

    final now = DateTime.now();
    final tomorrow = DateTime(now.year, now.month, now.day + 1);
    final internet = await resolve(
      repo.addBill(BillDraft(title: 'Internet', amount: 1699, category: 'bills', frequency: 'monthly', nextDueOn: tomorrow)),
    );
    invalidateMoneyIn(container);
    await _settle(tester);
    expect(find.text('Internet'), findsWidgets);
    expect(find.text('Due tomorrow'), findsWidgets);
    expect(find.widgetWithText(TextButton, 'Mark paid'), findsOneWidget);

    await tester.tap(find.byTooltip('Notifications'));
    await _settle(tester);
    expect(find.text('REMINDERS'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Mark paid'), findsNWidgets(2));
    await tester.tapAt(const Offset(20, 20));
    await _settle(tester);

    await tester.tap(find.widgetWithText(TextButton, 'Mark paid'));
    await _settle(tester);
    await tester.tap(find.text('Paid ₱1,699'));
    await _settle(tester);
    expect(find.textContaining('Internet paid'), findsOneWidget);
    expect(find.widgetWithText(TextButton, 'Mark paid'), findsNothing);
    expect((await resolve(repo.transactions(month: now))).where((t) => t.title == 'Internet'), hasLength(1));

    await tester.tap(find.text('Undo'));
    await _settle(tester);
    expect(find.widgetWithText(TextButton, 'Mark paid'), findsOneWidget);
    expect((await resolve(repo.bills())).firstWhere((b) => b.id == internet.id).nextDueOn, tomorrow);
    expect((await resolve(repo.transactions(month: now))).where((t) => t.title == 'Internet'), isEmpty);
  });

  testWidgets('starting a nest: a few questions, the recovery key, the invite, then a ready nest', (tester) async {
    final repo = MockRepository(latency: Duration.zero, seed: false);
    final container = await _pumpApp(tester, {}, repo: repo);
    Future<T> resolve<T>(Future<T> f) async {
      await _settle(tester);
      return f;
    }

    FilledButton primary(String label) => tester.widget<FilledButton>(find.widgetWithText(FilledButton, label));
    Future<void> next([String label = 'Continue']) async {
      await tester.tap(find.widgetWithText(FilledButton, label));
      await _settle(tester);
    }

    await tester.tap(find.text('Start our nest'));
    await _settle(tester);
    expect(find.text("Hi! What's your name?"), findsOneWidget);
    // A name is required, and there's no Skip.
    expect(primary('Continue').onPressed, isNull);
    expect(find.text('Skip'), findsNothing);
    await tester.enterText(find.widgetWithText(TextField, 'What should we call you?'), 'Alex');
    await tester.pump();
    await next();

    expect(find.text('And your partner?'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, "Your partner's name"), 'Sam');
    await tester.tap(find.text('Married'));
    await tester.pump();
    await next();

    expect(find.text('What are you saving for?'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    await tester.tap(find.text('Emergency fund'));
    await tester.tap(find.text('Travel'));
    await tester.pump();
    await next();

    expect(find.text('Any family plans ahead?'), findsOneWidget);
    await tester.tap(find.text('Having kids'));
    await tester.pump();
    await next();

    expect(find.text('How do you handle money?'), findsOneWidget);
    await tester.tap(find.text('Partly shared'));
    await tester.pump();
    await next();

    expect(find.text('A monthly budget together?'), findsOneWidget);
    await tester.tap(find.text('₱30,000'));
    await tester.pump();
    await next('Create our nest');

    expect(find.text('Save your recovery key'), findsOneWidget);
    expect(find.text('K7QM'), findsOneWidget);
    expect(primary('Continue').onPressed, isNull);
    await tester.tap(find.text("I've saved it somewhere safe"));
    await tester.pump();
    await next();

    expect(find.text('Invite Sam'), findsOneWidget);
    expect(find.text('NEST01'), findsOneWidget);
    await tester.tap(find.text("I'll do it later"));
    await _settle(tester);

    expect(find.text('Your nest is ready'), findsOneWidget);
    expect(find.text('Monthly budget'), findsOneWidget);
    expect(find.text('Emergency Fund'), findsOneWidget);
    await tester.ensureVisible(find.text('Go to our nest'));
    await tester.pump();
    await tester.tap(find.text('Go to our nest'));
    await _settle(tester);

    expect(find.text('Alex & Sam'), findsOneWidget);
    expect(find.text('₱30,000'), findsWidgets);
    final goals = (await resolve(repo.goals())).map((g) => g.name).toList();
    expect(goals, unorderedEquals(['Emergency Fund', 'Travel Fund', 'Baby Fund']));
    expect(container.read(sessionProvider).value!.couple!.stage, 'married');
  });

  testWidgets('joining a partner: only a name and the code, then their nest', (tester) async {
    final analytics = _RecordingAnalytics();
    await _pumpApp(
      tester,
      {},
      repo: MockRepository(latency: Duration.zero, seed: false),
      overrides: [analyticsProvider.overrideWithValue(analytics)],
    );

    await tester.tap(find.text('I have an invite code'));
    await _settle(tester);
    await tester.enterText(find.widgetWithText(TextField, 'What should we call you?'), 'Alex');
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await _settle(tester);

    expect(find.text('Enter the invite code'), findsOneWidget);
    expect(find.text('What are you saving for?'), findsNothing);
    expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Join nest')).onPressed, isNull);
    await tester.enterText(find.byType(TextField).last, 'nest01');
    await tester.pump();
    expect(find.text('N'), findsOneWidget, reason: 'upper-cased into the boxes');
    await tester.tap(find.widgetWithText(FilledButton, 'Join nest'));
    await _settle(tester);

    expect(find.text('Save your recovery key'), findsOneWidget);
    await tester.tap(find.text("I've saved it somewhere safe"));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await _settle(tester);

    // No invite (they're already two) and no theme picker (it's shared).
    expect(find.text("Welcome to Sam's nest"), findsOneWidget);
    expect(find.text('Pick your colours'), findsNothing);
    await tester.tap(find.text('Go to our nest'));
    await _settle(tester);
    expect(find.text('Left to spend'), findsOneWidget);
    expect(analytics.events, [AnalyticsEvent.partnerJoined, AnalyticsEvent.onboardingComplete]);
  });

  testWidgets('a recovery key not yet confirmed comes back after the app restarts', (tester) async {
    final repo = MockRepository(latency: Duration.zero, seed: false);
    final container = await _pumpApp(tester, {}, repo: repo);
    final start = container.read(sessionProvider.notifier).start('Alex', const OnboardingProfile());
    await _settle(tester);
    await start;
    expect(find.text('Save your recovery key'), findsOneWidget);

    // The app is closed on the key screen: the session reloads from scratch.
    container.invalidate(pendingRecoveryKeyProvider);
    container.invalidate(sessionProvider);
    await _settle(tester);
    expect(container.read(pendingRecoveryKeyProvider), 'K7QM-2WXP-9DTR-H4NB');
    expect(find.text('Save your recovery key'), findsOneWidget);

    await tester.tap(find.text("I've saved it somewhere safe"));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await _settle(tester);
    expect(await repo.pendingRecoveryKey(), isNull, reason: 'forgotten once confirmed');
  });

  testWidgets('a recovery key brings you back into your nest', (tester) async {
    await _pumpApp(tester, {});
    await tester.tap(find.text('I already have a nest'));
    await _settle(tester);
    expect(find.text('Back to your nest'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'ABCD1234');
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await _settle(tester);
    expect(find.text('Left to spend'), findsOneWidget, reason: 'an 8-character partner code signs you straight back in');
  });

  testWidgets('a wrong recovery key is refused', (tester) async {
    await _pumpApp(tester, {});
    await tester.tap(find.text('I already have a nest'));
    await _settle(tester);
    await tester.tap(find.text('Recovery key').first);
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'NOPE-NOPE-NOPE-NOPE');
    await tester.tap(find.widgetWithText(FilledButton, 'Continue'));
    await _settle(tester);
    expect(find.textContaining("doesn't match any nest"), findsOneWidget);
    expect(find.text('Back to your nest'), findsOneWidget);
  });

  testWidgets('Personalize re-links a phone and asks before removing this one', (tester) async {
    final container = await _signedIn(tester);
    container.read(routerProvider).go('/us/personalize');
    await _settle(tester);
    await tester.tap(find.text('Settings'));
    await _settle(tester);
    expect(find.textContaining('Anonymous: no email, no password'), findsOneWidget);

    await tester.tap(find.text('Re-link a phone'));
    await _settle(tester);
    expect(find.text('Re-link Sam'), findsOneWidget);
    expect(find.text('QX4M7KDP'), findsOneWidget);
    await tester.tap(find.text('Done'));
    await _settle(tester);

    await tester.scrollUntilVisible(find.text('Remove this phone'), 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Remove this phone'));
    await _settle(tester);
    expect(find.text('Remove this phone?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await _settle(tester);
    expect(container.read(sessionProvider).value, isNotNull);
  });

  testWidgets('deleting your account needs your recovery key and a tick, then signs you out', (tester) async {
    final container = await _signedIn(tester);
    container.read(routerProvider).go('/us/personalize');
    await _settle(tester);
    await tester.tap(find.text('Settings'));
    await _settle(tester);

    await tester.scrollUntilVisible(find.text('Delete account'), 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Delete account'));
    await _settle(tester);
    expect(find.text('Delete your account?'), findsOneWidget);
    expect(find.textContaining('Sam keeps your nest'), findsOneWidget);
    final deleteButton = find.widgetWithText(FilledButton, 'Delete account');
    expect(tester.widget<FilledButton>(deleteButton).onPressed, isNull);

    // A wrong key is refused, and nothing changes.
    await tester.enterText(find.byType(TextField), 'AAAA-BBBB-CCCC-DDDD');
    await tester.tap(find.byType(Checkbox));
    await _settle(tester);
    await tester.tap(deleteButton);
    await _settle(tester);
    expect(find.text("That isn't your recovery key."), findsOneWidget);
    expect(container.read(sessionProvider).value, isNotNull);

    await tester.enterText(find.byType(TextField), MockRepository.demoKey);
    await tester.tap(deleteButton);
    await _settle(tester);
    expect(container.read(sessionProvider).value, isNull);
    expect(find.text('Better money,\nhappier together.'), findsOneWidget);
  });

  test('a partner who deleted their account is "Former partner" and never the payer', () {
    final me = Me.fromJson({
      'id': 2,
      'name': 'Sam',
      'couple': {
        'id': 1,
        'invite_code': 'NEST01',
        'theme': 'sage',
        'members': [
          {'id': 1, 'name': 'Former partner', 'deleted': true},
          {'id': 2, 'name': 'Sam'},
        ],
      },
    });
    expect(me.partner?.deleted, isTrue);
    expect(me.activePartner, isNull);
    expect(me.coupleNames, 'Sam');
  });

  testWidgets("a goal's target can be edited", (tester) async {
    final repo = MockRepository(latency: Duration.zero);
    final container = await _signedIn(tester, repo: repo);
    container.read(routerProvider).go('/goals');
    await _settle(tester);

    await tester.tap(find.byTooltip('Options for New Home'));
    await _settle(tester);
    await tester.tap(find.text('Edit goal'));
    await _settle(tester);
    expect(find.text('Edit goal'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, '2,000,000'), '2500000');
    await tester.tap(find.text('Save changes'));
    await _settle(tester);

    final goals = repo.goals();
    await _settle(tester);
    expect((await goals).firstWhere((g) => g.name == 'New Home').target, 2500000);
  });

  testWidgets('a transfer that completes a goal celebrates it', (tester) async {
    await _signedIn(tester);

    await tester.tap(find.text('Transfer'));
    await _settle(tester);
    await tester.tap(find.text('Emergency Fund').last);
    await tester.enterText(find.widgetWithText(TextField, 'Amount'), '35000');
    await tester.pump();
    await tester.tap(find.text('Transfer ₱35,000 to Emergency Fund'));
    await _settle(tester);

    expect(find.text('You reached Emergency Fund!'), findsOneWidget);
    await tester.tap(find.text('Yay!'));
    await _settle(tester);
    expect(find.text('You reached Emergency Fund!'), findsNothing);
  });

  testWidgets('cancelling a goal releases its savings, and it can be restored', (tester) async {
    final repo = MockRepository(latency: Duration.zero);
    final container = await _signedIn(tester, repo: repo);
    Future<T> resolve<T>(Future<T> f) async {
      await _settle(tester);
      return f;
    }

    container.read(routerProvider).go('/goals');
    await _settle(tester);
    await tester.scrollUntilVisible(find.byTooltip('Options for Japan Trip'), 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byTooltip('Options for Japan Trip'));
    await _settle(tester);
    await tester.tap(find.text('Cancel goal'));
    await _settle(tester);
    expect(find.text('Cancel Japan Trip?'), findsOneWidget);
    expect(find.textContaining('₱12,000 you saved will be released'), findsOneWidget);
    // Keep and Cancel sit side by side, Keep on the left.
    final keep = tester.getCenter(find.text('Keep goal'));
    final confirm = tester.getCenter(find.widgetWithText(FilledButton, 'Cancel goal'));
    expect(keep.dy, moreOrLessEquals(confirm.dy, epsilon: 1));
    expect(keep.dx, lessThan(confirm.dx));
    await tester.tap(find.widgetWithText(FilledButton, 'Cancel goal'));
    await _settle(tester);

    expect(find.text('Japan Trip cancelled'), findsOneWidget);
    expect(find.byTooltip('Options for Japan Trip'), findsNothing);
    expect((await resolve(repo.transactions(month: DateTime.now()))).where((t) => t.isRelease), hasLength(1));

    // Undo (before the message times out) restores it straight away.
    await tester.tap(find.text('Undo'));
    await _settle(tester);
    expect((await resolve(repo.goals())).firstWhere((g) => g.name == 'Japan Trip').cancelled, isFalse);
    expect((await resolve(repo.transactions(month: DateTime.now()))).where((t) => t.isRelease), isEmpty);

    // Cancel again: the release is logged, and Japan Trip isn't offered for transfers.
    await resolve(repo.cancelGoal((await resolve(repo.goals())).firstWhere((g) => g.name == 'Japan Trip').id));
    invalidateMoneyIn(container);
    await _settle(tester);
    final txns = await resolve(repo.transactions(month: DateTime.now()));
    expect(txns.where((t) => t.isRelease && t.title == 'Released from Japan Trip' && t.amount == 12000), hasLength(1));
    final active = await resolve(container.read(activeGoalsProvider.future));
    expect(active.map((g) => g.name), isNot(contains('Japan Trip')));

    // Restore from the Cancelled section.
    await tester.scrollUntilVisible(find.text('Cancelled goals (1)'), 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.text('Cancelled goals (1)'));
    await _settle(tester);
    expect(find.text('₱12,000 released · ${shortDate(DateTime.now())}'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Restore'), 200, scrollable: find.byType(Scrollable).first);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -200));
    await _settle(tester);
    await tester.tap(find.text('Restore'));
    await _settle(tester);
    expect(find.text('Japan Trip is back'), findsOneWidget);
    expect(find.text('Cancelled goals (1)'), findsNothing);
  });

  testWidgets('Activity filters by category, payer and type, with matching totals', (tester) async {
    final container = await _signedIn(tester);
    container.read(routerProvider).go('/activity');
    await _settle(tester);
    expect(find.text('Electricity Bill'), findsOneWidget);

    // Sam's food only.
    await tester.tap(find.byTooltip('Filters'));
    await _settle(tester);
    await tester.tap(find.text('Sam').last);
    await tester.scrollUntilVisible(find.widgetWithText(FilterChip, 'Food & Dining'), 100, scrollable: find.byType(Scrollable).last);
    await _settle(tester);
    await tester.tap(find.widgetWithText(FilterChip, 'Food & Dining'));
    await tester.pump();
    await tester.tap(find.text('Show 1 result'));
    await _settle(tester);
    expect(find.text('Groceries'), findsOneWidget);
    expect(find.text('Electricity Bill'), findsNothing);
    expect(find.text('1 transaction · ₱1,250 out'), findsOneWidget);
    expect(find.textContaining('left over in these results'), findsNothing, reason: 'more out than in');

    // Removing a chip widens the results again.
    // The chip row scrolls sideways; bring the chip's ✕ into view first.
    await tester.ensureVisible(find.widgetWithText(InputChip, 'Paid by Sam'));
    await _settle(tester);
    await tester.tap(find.descendant(of: find.widgetWithText(InputChip, 'Paid by Sam'), matching: find.byType(Icon)).last);
    await _settle(tester);
    expect(find.text('2 transactions · ₱5,050 out'), findsOneWidget, reason: 'both food entries');

    // Income only: just the salary, nothing out.
    await tester.tap(find.byTooltip('Filters'));
    await _settle(tester);
    await tester.tap(find.text('Reset'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilterChip, 'Income'));
    await tester.pump();
    await tester.tap(find.text('Show 1 result'));
    await _settle(tester);
    expect(find.text('Salary'), findsOneWidget);
    expect(find.text('1 transaction · ₱0 out'), findsOneWidget);

    // Nothing matches: income in the food category.
    await tester.tap(find.byTooltip('Filters'));
    await _settle(tester);
    await tester.scrollUntilVisible(find.widgetWithText(FilterChip, 'Food & Dining'), 100, scrollable: find.byType(Scrollable).last);
    await _settle(tester);
    await tester.tap(find.widgetWithText(FilterChip, 'Food & Dining'));
    await tester.pump();
    await tester.tap(find.text('Show 0 results'));
    await _settle(tester);
    expect(find.text('No matches'), findsOneWidget);
    await tester.tap(find.text('Clear filters'));
    await _settle(tester);
    expect(find.text('Electricity Bill'), findsOneWidget);
  });

  testWidgets('a custom date range spans months', (tester) async {
    final repo = MockRepository(latency: Duration.zero);
    final container = await _signedIn(tester, repo: repo);
    Future<T> resolve<T>(Future<T> f) async {
      await _settle(tester);
      return f;
    }

    final now = DateTime.now();
    final lastMonth = DateTime(now.year, now.month - 1, 15);
    await resolve(
      repo.addTransaction(
        TxnDraft(
          type: 'expense',
          amount: 640,
          category: 'food',
          title: 'Old dinner',
          paymentMethod: 'cash',
          isSplit: true,
          occurredOn: lastMonth,
        ),
      ),
    );
    final thisMonth = await resolve(container.read(transactionsProvider((monthStart(now), '')).future));
    expect(thisMonth.map((t) => t.title), isNot(contains('Old dinner')));
    final range = await resolve(container.read(transactionsRangeProvider((DateTime(now.year, now.month - 1, 1), now, '')).future));
    expect(range.map((t) => t.title), containsAll(['Old dinner', 'Weekly groceries']));
  });

  testWidgets("a goal's cover photo replaces its painted scene, and can be removed", (tester) async {
    final png = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAQAAAAECAIAAAAmkwkpAAAAE0lEQVR4nGMM6ElhgAEmOAsvBwA/cAFIjcJkMQAAAABJRU5ErkJggg==');
    final repo = MockRepository(latency: Duration.zero);
    final container = await _signedIn(tester, repo: repo, overrides: [photoPickerProvider.overrideWithValue((_) async => png)]);
    Future<T> resolve<T>(Future<T> f) async {
      await _settle(tester);
      return f;
    }

    Future<Goal> japan() async => (await resolve(repo.goals())).firstWhere((g) => g.name == 'Japan Trip');
    final photos = find.descendant(of: find.byType(SceneBanner), matching: find.byType(Image));

    container.read(routerProvider).go('/goals');
    await _settle(tester);
    expect(photos, findsNothing);
    // The painted scene fills its banner (it once collapsed to nothing).
    final banner = find.byType(SceneBanner).first;
    final scene = find.descendant(of: banner, matching: find.byType(CustomPaint)).last;
    expect(tester.getSize(scene), tester.getSize(banner));
    expect(tester.getSize(banner).height, greaterThan(0));

    await tester.scrollUntilVisible(find.byTooltip('Options for Japan Trip'), 300, scrollable: find.byType(Scrollable).first);
    await tester.tap(find.byTooltip('Options for Japan Trip'));
    await _settle(tester);
    await tester.tap(find.text('Cover photo'));
    await _settle(tester);
    expect(find.text('Remove photo'), findsNothing);
    // Title, row icons and the note share one 24px inset.
    final sheetLeft = tester.getTopLeft(find.byType(BottomSheet)).dx;
    final titleLeft = tester.getTopLeft(find.text('Cover photo for Japan Trip')).dx;
    expect(titleLeft - sheetLeft, moreOrLessEquals(24, epsilon: 0.5));
    final photoBadge = find.ancestor(of: find.byIcon(AppIcons.photos).last, matching: find.byType(PastelIcon));
    expect(tester.getTopLeft(photoBadge).dx, moreOrLessEquals(titleLeft, epsilon: 0.5));
    expect(tester.getTopLeft(find.textContaining('Only you and Sam')).dx, moreOrLessEquals(titleLeft, epsilon: 0.5));
    await tester.tap(find.text('Choose photo'));
    await _settle(tester);

    expect(find.text('Cover photo updated'), findsOneWidget);
    final id = (await japan()).id;
    expect((await japan()).photoVersion, isNotNull);
    expect(await resolve(repo.goalPhoto(id)), png);
    expect(photos, findsWidgets);

    // Remove it: the painted scene comes back.
    await tester.tap(find.byTooltip('Options for Japan Trip'));
    await _settle(tester);
    await tester.tap(find.text('Cover photo'));
    await _settle(tester);
    await tester.tap(find.text('Remove photo'));
    await _settle(tester);
    expect(find.text('Photo removed'), findsOneWidget);
    expect((await japan()).photoVersion, isNull);
    expect(photos, findsNothing);
  });

  testWidgets('you can add and remove your profile photo', (tester) async {
    // A 1×1 PNG stands in for the photo picker.
    final png = base64Decode('iVBORw0KGgoAAAANSUhEUgAAAAQAAAAECAIAAAAmkwkpAAAAE0lEQVR4nGMM6ElhgAEmOAsvBwA/cAFIjcJkMQAAAABJRU5ErkJggg==');
    final repo = MockRepository(latency: Duration.zero);
    final container = await _signedIn(tester, repo: repo, overrides: [photoPickerProvider.overrideWithValue((_) async => png)]);
    Future<T> resolve<T>(Future<T> f) async {
      await _settle(tester);
      return f;
    }

    bool hasPhoto() => find
        .byWidgetPredicate((w) => w is Container && w.decoration is BoxDecoration && (w.decoration as BoxDecoration).image != null)
        .evaluate()
        .isNotEmpty;
    expect(find.byType(MascotBadge), findsOneWidget);

    container.read(routerProvider).go('/us/personalize');
    await _settle(tester);
    await tester.tap(find.text('Settings'));
    await _settle(tester);
    expect(hasPhoto(), isFalse);
    await tester.tap(find.byTooltip('Change your photo'));
    await _settle(tester);
    expect(find.text('Remove photo'), findsNothing);
    await tester.tap(find.text('Choose photo'));
    await _settle(tester);

    expect(find.text('Photo updated'), findsOneWidget);
    expect(container.read(meProvider).user.avatarVersion, isNotNull);
    expect(await resolve(repo.avatar(1)), png);
    expect(hasPhoto(), isTrue);

    // Home's badge shows photos instead of the birds.
    container.read(routerProvider).go('/home');
    await _settle(tester);
    expect(find.byType(MascotBadge), findsNothing);
    expect(find.descendant(of: find.byType(CoupleBadge), matching: find.byType(Image)), findsOneWidget);

    // Remove it again.
    container.read(routerProvider).go('/us/personalize');
    await _settle(tester);
    await tester.tap(find.text('Settings'));
    await _settle(tester);
    await tester.tap(find.byTooltip('Change your photo'));
    await _settle(tester);
    await tester.tap(find.text('Remove photo'));
    await _settle(tester);
    expect(find.text('Photo removed'), findsOneWidget);
    expect(container.read(meProvider).user.avatarVersion, isNull);
    container.read(routerProvider).go('/home');
    await _settle(tester);
    expect(find.byType(MascotBadge), findsOneWidget);
  });

  testWidgets('the monthly recap sums up the month and can be shared', (tester) async {
    Uint8List? shared;
    final container = await _signedIn(
      tester,
      overrides: [
        shareImageProvider.overrideWithValue((png, name) async {
          shared = png;
          return true;
        }),
      ],
    );
    container.read(routerProvider).go('/home/recap');
    await _settle(tester);

    expect(find.text('₱17,780 spent'), findsOneWidget);
    expect(find.text('of ₱32,000 budget · 56%'), findsOneWidget);
    expect(find.textContaining('under budget. Nicely done!'), findsOneWidget);
    expect(find.text('Bills & Utilities'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Sam covered 51% of spending.'), 200, scrollable: find.byType(Scrollable).last);

    await tester.tap(find.byTooltip('Share recap'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 800)));
    await _settle(tester);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await _settle(tester);
    expect(shared, isNotNull);
    expect(shared!.sublist(1, 4), 'PNG'.codeUnits, reason: 'a PNG image');

    // The month before has nothing logged.
    await tester.tap(find.byTooltip('Previous month'));
    await _settle(tester);
    expect(find.textContaining('Nothing to recap for'), findsOneWidget);
  });

  testWidgets('Activity opens the recap for the month you are looking at', (tester) async {
    final container = await _signedIn(tester);
    container.read(routerProvider).go('/activity');
    await _settle(tester);
    await tester.tap(find.byTooltip('Monthly recap'));
    await _settle(tester);
    expect(find.text('₱17,780 spent'), findsOneWidget);
  });

  testWidgets("in a month's first week Home offers last month's recap", (tester) async {
    final early = DateTime(2026, 11, 2);
    final container = await _signedIn(tester, overrides: [nowProvider.overrideWithValue(() => early)]);
    expect(find.text('Your October recap is ready'), findsOneWidget);
    await tester.tap(find.byTooltip('Dismiss recap'));
    await _settle(tester);
    expect(find.text('Your October recap is ready'), findsNothing);
    expect(container.read(prefsProvider).getBool('recap_seen_2026-10'), isTrue);
  });

  testWidgets('no recap nudge after the first week', (tester) async {
    await _signedIn(tester, overrides: [nowProvider.overrideWithValue(() => DateTime(2026, 11, 12))]);
    expect(find.textContaining('recap is ready'), findsNothing);
  });

  // The demo seeds Alex's pay on the 15th & 30th and Sam's on the 25th, from tomorrow.
  DateTime seededPayday(List<int> days) {
    final now = DateTime.now();
    return firstPaydayOnOrAfter(days, DateTime(now.year, now.month, now.day + 1));
  }

  testWidgets('on payday Home asks to log it; the amount can change and Undo puts it back', (tester) async {
    final repo = MockRepository(latency: Duration.zero);
    final payday = seededPayday(const [15, 30]);
    await _signedIn(tester, repo: repo, overrides: [nowProvider.overrideWithValue(() => payday)]);
    Future<T> resolve<T>(Future<T> f) async {
      await _settle(tester);
      return f;
    }

    expect(find.text('Payday! Log your Salary'), findsOneWidget);
    expect(find.text('₱22,500 · Payday today'), findsOneWidget);
    expect(find.text('Payday today'), findsNothing, reason: 'the card line steps aside for the strip');
    await tester.tap(find.text('Log it'));
    await _settle(tester);
    expect(find.text('Did your Salary come in?'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Amount received'), '23000');
    await _settle(tester);
    await tester.tap(find.text('Log ₱23,000'));
    await _settle(tester);

    expect(find.textContaining('Salary logged · next payday'), findsOneWidget);
    expect(find.text('Payday! Log your Salary'), findsNothing);
    final txns = await resolve(repo.transactions(month: DateTime.now()));
    expect(txns.where((t) => t.isIncome && t.title == 'Salary' && t.amount == 23000), hasLength(1));

    await tester.tap(find.text('Undo'));
    await _settle(tester);
    expect(find.text('Payday! Log your Salary'), findsOneWidget);
    final after = await resolve(repo.transactions(month: DateTime.now()));
    expect(after.where((t) => t.amount == 23000), isEmpty);
  });

  testWidgets('before payday the card shows when it is and what you can spend a day', (tester) async {
    final a = seededPayday(const [15, 30]);
    final b = seededPayday(const [25]);
    final soonest = a.isBefore(b) ? a : b;
    await _signedIn(tester, overrides: [nowProvider.overrideWithValue(() => soonest.subtract(const Duration(days: 3)))]);
    expect(find.textContaining('recap is ready'), findsNothing);
    expect(find.text('Payday! Log your Salary'), findsNothing);
    expect(find.text('Payday in 3 days'), findsOneWidget);
    expect(find.textContaining(RegExp(r'^₱[\d,]+ a day$'), findRichText: true), findsOneWidget);
  });

  testWidgets("a partner's payday is never nagged, and only your own can be logged", (tester) async {
    final repo = MockRepository(latency: Duration.zero);
    final sams = seededPayday(const [25]);
    final container = await _signedIn(tester, repo: repo, overrides: [nowProvider.overrideWithValue(() => sams)]);
    Future<T> resolve<T>(Future<T> f) async {
      await _settle(tester);
      return f;
    }

    // With only Sam's payday left, nothing asks Alex to log it.
    await resolve(repo.deletePayday(1));
    container.invalidate(dashboardProvider);
    await _settle(tester);
    expect(find.text('Payday! Log your Salary'), findsNothing);
    expect(find.text('Payday today'), findsOneWidget);

    container.read(routerProvider).go('/home/budgets');
    await _settle(tester);
    await tester.scrollUntilVisible(find.text("Sam's Salary"), 200, scrollable: find.byType(Scrollable).last);
    expect(find.byTooltip('Log Salary'), findsNothing);
    expect(find.textContaining('Monthly · 25th'), findsOneWidget);
    // Let entrance animations started by the scroll finish.
    await _settle(tester);
  });

  testWidgets('a payday can be added from the Budgets page', (tester) async {
    final container = await _signedIn(tester);
    container.read(routerProvider).go('/home/budgets');
    await _settle(tester);
    await tester.scrollUntilVisible(find.text('Paydays'), 200, scrollable: find.byType(Scrollable).last);
    await tester.ensureVisible(find.text('Add payday'));
    await _settle(tester);
    await tester.tap(find.text('Add payday'));
    await _settle(tester);
    expect(find.text('New payday'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextField, 'Name'), 'Freelance');
    await tester.enterText(find.widgetWithText(TextField, 'Usual take-home pay'), '5000');
    await tester.tap(find.text('Weekly'));
    await _settle(tester);
    expect(find.text('Next payday'), findsOneWidget);
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Add payday'));
    await tester.tap(find.widgetWithText(FilledButton, 'Add payday'));
    await _settle(tester);

    expect(find.text('New payday'), findsNothing);
    await tester.scrollUntilVisible(find.text('Freelance'), 200, scrollable: find.byType(Scrollable).last);
    expect(find.textContaining('Every week'), findsOneWidget);
    expect(find.byTooltip('Log Freelance'), findsOneWidget);
  });

  testWidgets('Home shows each wallet as a small card, and the Wallets page as full cards', (tester) async {
    final container = await _signedIn(tester);
    await tester.scrollUntilVisible(find.text('Wallets'), 200, scrollable: find.byType(Scrollable).first);
    expect(find.bySemanticsLabel('Our Maya, ₱6,000'), findsOneWidget);
    expect(find.bySemanticsLabel('BPI Credit, ₱6,300 owed'), findsOneWidget);

    await tester.ensureVisible(find.bySemanticsLabel('GCash, ₱4,200'));
    await _settle(tester);
    await tester.tap(find.bySemanticsLabel('GCash, ₱4,200'));
    await _settle(tester);
    expect(find.text('Our Wallets'), findsOneWidget);
    expect(find.text('₱11,700 across 4 wallets · ₱6,300 owed on cards', findRichText: true), findsOneWidget);
    // Opens on the card that was tapped: its month below.
    expect(find.text('Electricity Bill'), findsOneWidget);
    expect(find.text('Correct balance'), findsOneWidget);

    await tester.tap(find.text("Sam's"));
    await _settle(tester);
    // Sam keeps the BDO balance private.
    // (Sam's Cash, the next card along, is private too.)
    expect(find.text('Balance private'), findsWidgets);
    expect(find.textContaining('Sam keeps this wallet'), findsOneWidget);
    expect(find.text('Correct balance'), findsNothing);
    expect(container.read(routerProvider).state.uri.path, '/home/wallets');
  });

  testWidgets('a new wallet is added with its brand, and spending from it lowers its balance', (tester) async {
    final repo = MockRepository(latency: Duration.zero);
    final container = await _signedIn(tester, repo: repo);
    Future<T> resolve<T>(Future<T> f) async {
      await _settle(tester);
      return f;
    }

    container.read(routerProvider).go('/home/wallets');
    await _settle(tester);
    await tester.tap(find.byTooltip('Add wallet'));
    await _settle(tester);
    expect(find.text('New wallet'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('MariBank'));
    await _settle(tester);
    await tester.enterText(find.widgetWithText(TextField, 'Balance now'), '2500');
    await _settle(tester);
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Add MariBank'));
    await tester.tap(find.widgetWithText(FilledButton, 'Add MariBank'));
    await _settle(tester);
    final mari = (await resolve(repo.wallets())).firstWhere((w) => w.name == 'MariBank');
    expect(mari.provider, 'maribank');
    expect(mari.kind, 'debit');
    expect(mari.balance, 2500);

    // Log a ₱300 expense paid with it.
    container.read(routerProvider).push('/add');
    await _settle(tester);
    await tester.enterText(find.byType(TextField).first, '300');
    await _settle(tester);
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'MariBank'));
    await tester.pump();
    await tester.tap(find.widgetWithText(ChoiceChip, 'MariBank'));
    await _settle(tester);
    await tester.tap(find.text('Save'));
    await _settle(tester);
    final after = (await resolve(repo.wallets())).firstWhere((w) => w.id == mari.id);
    expect(after.balance, 2200);
    expect(container.read(prefsProvider).getInt('last_wallet_id'), mari.id);

    // Next time it's already picked.
    container.read(routerProvider).push('/add');
    await _settle(tester);
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'MariBank'));
    expect(tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'MariBank')).selected, isTrue);
  });

  testWidgets("a wallet's balance can be corrected, and a shared wallet means shared spending", (tester) async {
    final repo = MockRepository(latency: Duration.zero);
    final container = await _signedIn(tester, repo: repo);
    Future<T> resolve<T>(Future<T> f) async {
      await _settle(tester);
      return f;
    }

    container.read(routerProvider).go('/home/wallets?id=2');
    await _settle(tester);
    await tester.tap(find.text('Correct balance'));
    await _settle(tester);
    expect(find.text('Correct GCash'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Balance'), '3950');
    await tester.tap(find.text('Save balance'));
    await _settle(tester);
    expect(find.text('GCash balance updated'), findsOneWidget);
    expect((await resolve(repo.wallets())).firstWhere((w) => w.id == 2).balance, 3950);

    container.read(routerProvider).push('/add');
    await _settle(tester);
    await tester.scrollUntilVisible(find.text('Paid by'), 150, scrollable: _addForm);
    expect(find.text('Paid by'), findsOneWidget);
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'Our Maya · Ours'));
    await tester.tap(find.widgetWithText(ChoiceChip, 'Our Maya · Ours'));
    await _settle(tester);
    expect(find.text('Paid by'), findsNothing, reason: 'it came from the shared pot');
    // Sam's private BDO isn't offered to Alex.
    expect(find.widgetWithText(ChoiceChip, 'BDO Debit'), findsNothing);
  });

  testWidgets('with no wallets yet, Home and the Wallets page invite you to add one', (tester) async {
    final container = await _signedIn(tester, repo: MockRepository(latency: Duration.zero, seed: false));
    await tester.scrollUntilVisible(find.text('Add your wallets'), 200, scrollable: find.byType(Scrollable).first);
    // It's the last thing on Home; scroll it clear of the bottom bar.
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -300));
    await _settle(tester);
    await tester.tap(find.text('Add your wallets'));
    await _settle(tester);
    expect(container.read(routerProvider).state.uri.path, '/home/wallets');
    expect(find.text('Every peso, in one place'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('Add GCash'));
    await _settle(tester);
    expect(find.text('New wallet'), findsOneWidget);
    expect(find.widgetWithText(FilledButton, 'Add GCash'), findsOneWidget);
  });

  testWidgets('swiping or tapping the next card shows that wallet', (tester) async {
    final container = await _signedIn(tester);
    container.read(routerProvider).go('/home/wallets');
    await _settle(tester);
    expect(find.text('Our share'), findsOneWidget, reason: "Our Maya first, with Sam's top-up");
    // Only its left edge peeks in.
    await tester.tapAt(tester.getTopLeft(find.byKey(const ValueKey('wallet-card-2'))) + const Offset(16, 100));
    await _settle(tester);
    expect(find.text('Electricity Bill'), findsOneWidget);
    await tester.drag(find.byType(PageView), const Offset(-300, 0));
    await _settle(tester);
    expect(find.text('Weekly groceries'), findsOneWidget, reason: 'then the BPI card');
  });

  testWidgets('topping up the shared wallet moves money without spending it, and Undo reverses it', (tester) async {
    final repo = MockRepository(latency: Duration.zero);
    final container = await _signedIn(tester, repo: repo);
    Future<T> resolve<T>(Future<T> f) async {
      await _settle(tester);
      return f;
    }

    container.read(routerProvider).go('/home/wallets');
    await _settle(tester);
    await tester.tap(find.text('Top up'));
    await _settle(tester);
    expect(find.text('Top up Our Maya'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Amount'), '2000');
    await _settle(tester);
    await tester.tap(find.text('Move ₱2,000'));
    await _settle(tester);
    expect(find.text('Moved ₱2,000 to Our Maya'), findsOneWidget);

    var wallets = await resolve(repo.wallets());
    expect(wallets.firstWhere((w) => w.name == 'Our Maya').balance, 8000);
    expect(wallets.firstWhere((w) => w.name == 'GCash').balance, 2200);
    await tester.tap(find.text('Undo'));
    await _settle(tester);
    wallets = await resolve(repo.wallets());
    expect(wallets.firstWhere((w) => w.name == 'GCash').balance, 4200);

    await resolve(repo.moveMoney(fromWalletId: 2, toWalletId: 1, amount: 2000));
    // Not spending: the budget is untouched.
    expect((await resolve(repo.dashboard())).budget.spent, 17780);
    // Settle Up lists who put money in.
    final balance = await resolve(repo.balance());
    expect(balance.members.firstWhere((m) => m.name == 'Alex').toppedUpThisMonth, 2000);
    expect(balance.members.firstWhere((m) => m.name == 'Sam').toppedUpThisMonth, 3000);
    expect(balance.owes!.amount, 415, reason: 'top-ups never change who owes whom');
    container.read(routerProvider).go('/home/settle');
    await _settle(tester);
    await tester.scrollUntilVisible(find.text('Put into shared wallets'), 200, scrollable: find.byType(Scrollable).last);
    expect(find.text('Put into shared wallets'), findsOneWidget);
  });

  testWidgets('a credit card can be paid off from another wallet', (tester) async {
    final repo = MockRepository(latency: Duration.zero);
    final container = await _signedIn(tester, repo: repo);
    Future<T> resolve<T>(Future<T> f) async {
      await _settle(tester);
      return f;
    }

    container.read(routerProvider).go('/home/wallets?id=3');
    await _settle(tester);
    await tester.tap(find.text('Pay card'));
    await _settle(tester);
    expect(find.text('Pay BPI Credit'), findsOneWidget);
    // The amount owed is suggested.
    await tester.tap(find.text('Move ₱6,300'));
    await _settle(tester);
    final wallets = await resolve(repo.wallets());
    expect(wallets.firstWhere((w) => w.name == 'BPI Credit').balance, 0);

    container.read(routerProvider).go('/activity');
    await _settle(tester);
    expect(find.text('⇄ ₱6,300'), findsWidgets);
    expect(find.textContaining('Moved between wallets'), findsWidgets);
  });

  testWidgets('pay can land in a wallet, and its balance goes up when logged', (tester) async {
    final repo = MockRepository(latency: Duration.zero);
    final payday = seededPayday(const [15, 30]);
    final container = await _signedIn(tester, repo: repo, overrides: [nowProvider.overrideWithValue(() => payday)]);
    Future<T> resolve<T>(Future<T> f) async {
      await _settle(tester);
      return f;
    }

    final salary = (await resolve(repo.paydays())).firstWhere((d) => d.userId == 1);
    await resolve(
      repo.updatePayday(salary.id, PaydayDraft(amount: salary.amount, frequency: salary.frequency, days: salary.days, walletId: 2)),
    );
    container.invalidate(dashboardProvider);
    await _settle(tester);
    await tester.tap(find.text('Log it'));
    await _settle(tester);
    expect(find.textContaining('logged as income in GCash today'), findsOneWidget);
    await tester.tap(find.text('Log ₱22,500'));
    await _settle(tester);
    final gcash = (await resolve(repo.wallets())).firstWhere((w) => w.id == 2);
    expect(gcash.balance, 4200 + 22500);
  });

  testWidgets("a wallet's See all opens Activity filtered to it", (tester) async {
    final container = await _signedIn(tester);
    container.read(routerProvider).go('/home/wallets?id=2');
    await _settle(tester);
    await tester.ensureVisible(find.text('See all').last);
    await _settle(tester);
    await tester.tap(find.text('See all').last);
    await _settle(tester);
    expect(container.read(routerProvider).state.uri.path, '/activity');
    expect(find.widgetWithText(InputChip, 'GCash'), findsOneWidget);
    // (The Wallets page stays alive under Activity, so it can appear twice.)
    expect(find.text('Electricity Bill'), findsWidgets);
    expect(find.text('Weekly groceries'), findsNothing);
    expect(find.textContaining('Bills & Utilities · Alex · GCash'), findsOneWidget);
  });

  testWidgets('saving toward a goal can come from a wallet', (tester) async {
    final repo = MockRepository(latency: Duration.zero);
    await _signedIn(tester, repo: repo);
    Future<T> resolve<T>(Future<T> f) async {
      await _settle(tester);
      return f;
    }

    await tester.tap(find.text('Transfer'));
    await _settle(tester);
    await tester.tap(find.widgetWithText(ChoiceChip, '₱1,000'));
    await _settle(tester);
    await tester.tap(find.text('No wallet'));
    await _settle(tester);
    await tester.tap(find.text('GCash').last);
    await _settle(tester);
    await tester.tap(find.textContaining('Transfer ₱1,000'));
    await _settle(tester);
    final gcash = (await resolve(repo.wallets())).firstWhere((w) => w.id == 2);
    expect(gcash.balance, 3200);
    expect(container0(tester).read(prefsProvider).getInt('last_transfer_wallet_id'), 2);
  });

  testWidgets("the card shows what's left to spend, and what's actually in the shared wallets", (tester) async {
    final container = await _signedIn(tester);
    expect(find.text('Left to spend'), findsOneWidget);
    expect(find.text('Shared Balance'), findsNothing);
    // ₱14,220 left in the budget but only ₱6,000 in Our Maya: a gentle nudge.
    expect(find.bySemanticsLabel('In shared wallets, ₱6,000, top up?'), findsOneWidget);
    await tester.tap(find.bySemanticsLabel('In shared wallets, ₱6,000, top up?'));
    await _settle(tester);
    expect(container.read(routerProvider).state.uri.toString(), '/home/wallets?filter=ours');
    expect(find.byKey(const ValueKey('wallet-card-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('wallet-card-2')), findsNothing, reason: 'only shared wallets');
  });

  testWidgets('with no budget yet, the card shows the shared wallets instead', (tester) async {
    final repo = MockRepository(latency: Duration.zero, seed: false);
    final container = await _signedIn(tester, repo: repo);
    final add = repo.addWallet(const WalletDraft(name: 'Our Maya', kind: 'ewallet', provider: 'maya', isShared: true, balance: 2500));
    await _settle(tester);
    await add;
    container.invalidate(dashboardProvider);
    await _settle(tester);
    expect(find.text('In shared wallets'), findsOneWidget);
    expect(find.text('₱2,500'), findsWidgets);
    expect(find.text('Set your shared budget ›'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('^In shared wallets, ')), findsNothing, reason: 'no corner when it is the main figure');
  });

  testWidgets('withdrawing cash moves it into the Cash wallet, and a fee counts as spending', (tester) async {
    final repo = MockRepository(latency: Duration.zero);
    final container = await _signedIn(tester, repo: repo);
    Future<T> resolve<T>(Future<T> f) async {
      await _settle(tester);
      return f;
    }

    container.read(routerProvider).go('/home/wallets?id=2');
    await _settle(tester);
    await tester.ensureVisible(find.text('Withdraw cash'));
    await tester.tap(find.text('Withdraw cash'));
    await _settle(tester);
    expect(find.text('Withdraw cash'), findsWidgets, reason: 'the sheet title');
    await tester.enterText(find.widgetWithText(TextField, 'Amount'), '1000');
    await tester.enterText(find.widgetWithText(TextField, 'Fee (optional)'), '18');
    await _settle(tester);
    await tester.tap(find.text('Move ₱1,000 + ₱18 fee'));
    await _settle(tester);
    expect(find.text('Moved ₱1,000 to Cash'), findsOneWidget);
    var wallets = await resolve(repo.wallets());
    expect(wallets.firstWhere((w) => w.id == 2).balance, 4200 - 1018);
    expect(wallets.firstWhere((w) => w.id == 5).balance, 2500);

    // Undo takes the fee back too.
    await tester.tap(find.text('Undo'));
    await _settle(tester);
    wallets = await resolve(repo.wallets());
    expect(wallets.firstWhere((w) => w.id == 2).balance, 4200);
    expect((await resolve(repo.dashboard())).budget.spent, 17780);

    // The fee is spending; the move isn't.
    await resolve(repo.moveMoney(fromWalletId: 2, toWalletId: 5, amount: 1000, fee: 18));
    expect((await resolve(repo.dashboard())).budget.spent, 17780 + 18);
  });

  testWidgets('the built-in Cash wallet can be renamed but not removed', (tester) async {
    final repo = MockRepository(latency: Duration.zero);
    final container = await _signedIn(tester, repo: repo);
    container.read(routerProvider).go('/home/wallets?id=5');
    await _settle(tester);
    expect(find.text('Correct balance'), findsOneWidget);
    expect(find.text('Remove'), findsNothing);
    expect(find.text('Withdraw cash'), findsNothing);
    final refused = repo.archiveWallet(5).then((_) => false, onError: (Object _) => true);
    await _settle(tester);
    expect(await refused, isTrue);

    await tester.ensureVisible(find.text('Edit'));
    await tester.tap(find.text('Edit'));
    await _settle(tester);
    expect(find.textContaining('Your Cash wallet is built in'), findsOneWidget);
    expect(find.text('Type'), findsNothing);
    expect(find.text('GCash'), findsNothing, reason: 'no brand picker');
  });

  testWidgets('settling up can say which wallets the money left and landed in', (tester) async {
    final repo = MockRepository(latency: Duration.zero);
    final container = await _signedIn(tester, repo: repo);
    Future<T> resolve<T>(Future<T> f) async {
      await _settle(tester);
      return f;
    }

    container.read(routerProvider).go('/home/settle');
    await _settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Settle up'));
    await _settle(tester);
    // Your side starts on your Cash; Sam's wallets are Sam's to track.
    expect(find.text('Received in your wallet'), findsOneWidget);
    expect(find.text('Cash'), findsOneWidget);
    expect(find.textContaining("Sam's wallet"), findsNothing);
    await tester.tap(find.text('Record ₱415'));
    await _settle(tester);
    expect(find.text('Into Cash · ${shortDate(DateTime.now())}'), findsOneWidget);
    expect((await resolve(repo.wallets())).firstWhere((w) => w.id == 5).balance, 1500 + 415);

    await tester.tap(find.text('Undo'));
    await _settle(tester);
    expect((await resolve(repo.wallets())).firstWhere((w) => w.id == 5).balance, 1500);
    expect((await resolve(repo.balance())).owes!.amount, 415);
  });

  testWidgets('you can say where a settle-up your partner recorded landed', (tester) async {
    final repo = MockRepository(latency: Duration.zero);
    final container = await _signedIn(tester, repo: repo);
    // Sam records paying Alex back, without knowing Alex's wallets.
    final recorded = repo.settleUp(amount: 100, fromUserId: 2);
    await _settle(tester);
    await recorded;
    invalidateMoneyIn(container);

    container.read(routerProvider).go('/home/settle');
    await _settle(tester);
    await tester.scrollUntilVisible(
      find.text('Set your wallet'),
      200,
      scrollable: find.descendant(of: find.byType(SettleScreen), matching: find.byType(Scrollable)).first,
    );
    await tester.drag(find.byType(SettleScreen), const Offset(0, -200));
    await _settle(tester);
    await tester.tap(find.text('Set your wallet'));
    await _settle(tester);
    expect(find.text('Where it landed'), findsOneWidget);
    await tester.tap(find.text('Not tracked'));
    await _settle(tester);
    await tester.tap(find.text('Cash').last);
    await _settle(tester);
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await _settle(tester);

    expect(find.text('Wallet saved.'), findsOneWidget);
    expect(find.text('Into Cash · ${shortDate(DateTime.now())}'), findsOneWidget);
    expect(find.text('Set your wallet'), findsNothing);
  });

  testWidgets('a new expense is paid with Cash unless you pick another wallet or none', (tester) async {
    final repo = MockRepository(latency: Duration.zero);
    final container = await _signedIn(tester, repo: repo);
    Future<T> resolve<T>(Future<T> f) async {
      await _settle(tester);
      return f;
    }

    container.read(routerProvider).push('/add');
    await _settle(tester);
    await tester.enterText(find.byType(TextField).first, '120');
    await tester.scrollUntilVisible(find.widgetWithText(ChoiceChip, 'Cash'), 150, scrollable: _addForm);
    final chips = tester.widgetList<ChoiceChip>(find.byType(ChoiceChip)).toList();
    expect((chips.first.label as Text).data, 'Cash', reason: 'Cash comes first');
    expect(chips.first.selected, isTrue);
    expect(chips.every((c) => !c.showCheckmark!), isTrue);
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await _settle(tester);
    expect((await resolve(repo.wallets())).firstWhere((w) => w.id == 5).balance, 1500 - 120);

    // "No wallet" still works, and isn't overridden by the Cash default.
    container.read(routerProvider).push('/add');
    await _settle(tester);
    await tester.enterText(find.byType(TextField).first, '80');
    await _settle(tester);
    await tester.ensureVisible(find.widgetWithText(ChoiceChip, 'No wallet'));
    await tester.pump();
    await tester.tap(find.widgetWithText(ChoiceChip, 'No wallet'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'Save'));
    await _settle(tester);
    final txns = await resolve(repo.transactions(month: DateTime.now()));
    expect(txns.firstWhere((t) => t.amount == 80).walletId, isNull);
  });

  testWidgets('form sheets can be closed with a button', (tester) async {
    final container = await _signedIn(tester);
    container.read(routerProvider).go('/home/wallets');
    await _settle(tester);
    await tester.tap(find.byTooltip('Add wallet'));
    await _settle(tester);
    expect(find.text('New wallet'), findsOneWidget);
    await tester.tap(find.byTooltip('Close'));
    await _settle(tester);
    expect(find.text('New wallet'), findsNothing);
    expect(find.text('Our Wallets'), findsOneWidget);

    await tester.tap(find.text('Top up'));
    await _settle(tester);
    await tester.tap(find.byTooltip('Close'));
    await _settle(tester);
    expect(find.text('Top up Our Maya'), findsNothing);
    expect(find.textContaining('Moved ₱'), findsNothing, reason: 'closing moves nothing');
  });

  testWidgets('Home pairs Goals with Upcoming and Feels with the quote, wallets last', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    await _signedIn(tester);
    double top(String text) => tester.getTopLeft(find.text(text)).dy;
    double left(String text) => tester.getTopLeft(find.text(text)).dx;
    expect(top('Savings Goals'), moreOrLessEquals(top('Upcoming'), epsilon: 1));
    expect(left('Savings Goals'), lessThan(left('Upcoming')));
    expect(top('Pairnest Feels'), greaterThan(top('Upcoming')));
    expect(find.byType(QuoteCard), findsOneWidget);
    expect(tester.getTopLeft(find.byType(QuoteCard)).dy, lessThan(top('Pairnest Feels') + 20));
    expect(top('Wallets'), greaterThan(tester.getBottomLeft(find.byType(QuoteCard)).dy));
  });

  testWidgets('paired Home cards are equally tall, Feels is wider and opens its history', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 2;
    addTearDown(tester.view.reset);
    final container = await _signedIn(tester);
    Size card(String title) => tester.getSize(find.ancestor(of: find.text(title), matching: find.byType(PairnestCard)).first);
    expect(card('Savings Goals').height, card('Upcoming').height);
    final feels = card('Pairnest Feels');
    final quote = tester.getSize(find.descendant(of: find.byType(QuoteCard), matching: find.byType(PairnestCard)));
    expect(feels.height, quote.height);
    expect(feels.width, greaterThan(quote.width * 1.3));
    expect(find.text("You're doing great, together."), findsNothing);
    // Each spending category has its icon in the legend.
    expect(find.descendant(of: find.byType(SpendingDonut), matching: find.byType(CategoryIcon)), findsNWidgets(5));
    // ...beside its colour dot, matching the donut.
    expect(find.descendant(of: find.byType(SpendingDonut), matching: find.byType(CircleAvatar)), findsNWidgets(5));
    // The Home card is a little shorter than a real card, and "Budget used" is its own card below it.
    final cardBox = find.byType(WalletCard);
    final faceBottom = tester.getTopLeft(cardBox).dy + 216;
    expect(tester.getTopLeft(find.text('Budget used')).dy, greaterThan(faceBottom + 8));
    expect(
      tester.getSize(find.ancestor(of: find.text('Pairnest Card'), matching: find.byType(SizedBox)).first).height,
      lessThanOrEqualTo(216),
    );

    await tester.ensureVisible(find.byTooltip('View history'));
    await _settle(tester);
    await tester.tap(find.byTooltip('View history'));
    await _settle(tester);
    expect(container.read(routerProvider).state.uri.path, '/feelings');
  });

  testWidgets("logging for the partner offers shared wallets, never either person's own", (tester) async {
    final container = await _signedIn(tester);
    container.read(routerProvider).push('/add');
    await _settle(tester);
    await tester.enterText(find.byType(TextField).first, '120');
    await tester.scrollUntilVisible(find.text('Paid by'), 150, scrollable: _addForm);
    await _settle(tester);
    await tester.tap(find.text('Sam'));
    await _settle(tester);

    final labels = [for (final c in tester.widgetList<ChoiceChip>(find.byType(ChoiceChip))) (c.label as Text).data];
    // Only the shared wallet: Sam's BDO and Cash are Sam's to log, and Alex's can't pay for Sam.
    expect(labels, ['Our Maya · Ours', 'No wallet']);
    expect(tester.widget<ChoiceChip>(find.widgetWithText(ChoiceChip, 'No wallet')).selected, isTrue);
  });

  testWidgets("signing out forgets the account's data but keeps this phone's choices", (tester) async {
    final container = await _signedIn(tester);
    final prefs = container.read(prefsProvider);
    await prefs.setInt(PrefKeys.lastWallet, 2);
    await prefs.setInt(PrefKeys.lastSettleWallet, 5);
    await prefs.setBool(PrefKeys.recapSeen('2026-09'), true);
    await prefs.setBool(PrefKeys.hideAmounts, true);
    container.read(feedSeenProvider.notifier).markSeen();

    final out = container.read(sessionProvider.notifier).logout();
    await _settle(tester);
    await out;

    expect(container.read(sessionProvider).value, isNull);
    expect(
      [prefs.getInt(PrefKeys.lastWallet), prefs.getInt(PrefKeys.lastSettleWallet), prefs.getBool(PrefKeys.recapSeen('2026-09'))],
      [null, null, null],
    );
    expect(container.read(feedSeenProvider), isNull);
    expect(prefs.getBool(PrefKeys.hideAmounts), isTrue, reason: "hiding amounts is this phone's choice");
    expect(prefs.getBool(PrefKeys.onboarded), isTrue);
  });

  testWidgets('Phones lists where you are signed in and signs another phone out', (tester) async {
    final repo = MockRepository(latency: Duration.zero);
    final container = await _signedIn(tester, repo: repo);
    // A re-link adds this phone; the one from before stays signed in.
    final relink = container.read(sessionProvider.notifier).redeemRelink('QX4M-7KDP');
    await _settle(tester);
    await relink;

    container.read(routerProvider).go('/us/personalize');
    await _settle(tester);
    await tester.tap(find.text('Settings'));
    await _settle(tester);
    await tester.scrollUntilVisible(find.text('Phones'), 200, scrollable: find.byType(Scrollable).last);
    await tester.tap(find.text('Phones'));
    await _settle(tester);
    expect(find.text('This phone'), findsOneWidget);
    expect(find.text('Another phone'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Sign out'));
    await _settle(tester);
    expect(find.text('That phone was signed out.'), findsOneWidget);
    expect(find.text('Another phone'), findsNothing);
    final left = repo.devices();
    await _settle(tester);
    expect((await left).single.current, isTrue);
  });
}

ProviderContainer container0(WidgetTester tester) => ProviderScope.containerOf(tester.element(find.byType(MaterialApp).first));
