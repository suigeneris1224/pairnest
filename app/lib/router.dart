import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'core/motion/motion.dart';
import 'core/platform.dart';
import 'data/models.dart';
import 'data/providers.dart';
import 'features/activity/activity_screen.dart';
import 'features/auth/pair_screen.dart';
import 'features/budgets/budgets_screen.dart';
import 'features/expense/add_transaction_screen.dart';
import 'features/recap/recap_screen.dart';
import 'features/settle/settle_screen.dart';
import 'features/wallets/wallets_screen.dart';
import 'features/feelings/check_in_screen.dart';
import 'features/feelings/feelings_screen.dart';
import 'features/goals/goals_screen.dart';
import 'features/home/home_screen.dart';
import 'features/onboarding/invite_screen.dart';
import 'features/onboarding/onboarding_screen.dart';
import 'features/onboarding/ready_screen.dart';
import 'features/onboarding/recovery_key_screen.dart';
import 'features/onboarding/restore_screen.dart';
import 'features/planner/planner_screen.dart';
import 'features/shell/main_shell.dart';
import 'features/talks/money_talks_screen.dart';
import 'features/us/personalize_screen.dart';
import 'features/us/us_screen.dart';

final _rootKey = GlobalKey<NavigatorState>();

const _setupRoutes = ['/splash', '/onboarding', '/restore', '/recovery-key', '/pair', '/invite', '/ready'];

final routerProvider = Provider<GoRouter>((ref) {
  final refresh = ValueNotifier(0);
  void bump(Object? _, Object? _) => refresh.value++;
  ref.listen(sessionProvider, bump);
  ref.listen<String?>(pendingRecoveryKeyProvider, (_, _) => refresh.value++);
  ref.listen(themeChosenProvider, bump);
  ref.onDispose(refresh.dispose);

  String? guard(String loc, String target) => loc == target ? null : target;

  return GoRouter(
    navigatorKey: _rootKey,
    initialLocation: '/splash',
    refreshListenable: refresh,
    redirect: (context, state) {
      final loc = state.matchedLocation;
      final session = ref.read(sessionProvider);
      if (session.isLoading && !session.hasValue) {
        // Remember deep links (e.g. /#/goals on web) while the session loads.
        if (loc == '/splash') return null;
        return _setupRoutes.contains(loc) && loc != '/restore' ? '/splash' : '/splash?from=${Uri.encodeComponent(state.uri.toString())}';
      }
      final me = session.value;
      // No account yet: onboarding, or getting back into an existing nest.
      if (me == null) {
        if (loc == '/onboarding' || loc == '/restore') return null;
        return state.uri.queryParameters['from'] == '/restore' ? '/restore' : '/onboarding';
      }
      if (ref.read(pendingRecoveryKeyProvider) != null) return guard(loc, '/recovery-key');
      if (me.couple == null) return guard(loc, '/pair');
      // Last setup steps: the one who made the nest invites their partner
      // first; whoever joined goes straight to the welcome.
      if (!ref.read(themeChosenProvider)) {
        if (loc == '/invite' || loc == '/ready') return null;
        return me.partner == null ? '/invite' : '/ready';
      }
      if (!_setupRoutes.contains(loc)) return null;
      final from = state.uri.queryParameters['from'];
      return from != null && from.startsWith('/') && !_setupRoutes.contains(Uri.parse(from).path) ? from : '/home';
    },
    routes: [
      GoRoute(path: '/splash', pageBuilder: (_, state) => _page(state, const SplashScreen())),
      GoRoute(path: '/onboarding', pageBuilder: (_, state) => _page(state, const OnboardingScreen())),
      GoRoute(path: '/restore', pageBuilder: (_, state) => _page(state, const RestoreScreen())),
      GoRoute(path: '/recovery-key', pageBuilder: (_, state) => _page(state, const RecoveryKeyScreen())),
      GoRoute(path: '/pair', pageBuilder: (_, state) => _page(state, const PairScreen())),
      GoRoute(path: '/invite', pageBuilder: (_, state) => _page(state, const InviteScreen())),
      GoRoute(path: '/ready', pageBuilder: (_, state) => _page(state, const ReadyScreen())),
      GoRoute(
        path: '/add',
        parentNavigatorKey: _rootKey,
        pageBuilder: (_, state) {
          final type = state.uri.queryParameters['type'] ?? 'expense';
          final extra = state.extra;
          final existing = extra is TxnEditArgs ? extra.txn : (extra is Txn ? extra : null);
          final child = AddTransactionScreen(key: ValueKey('$type-${existing?.id}'), initialType: type, existing: existing);
          final origin = extra is TxnEditArgs ? extra.origin : null;
          return origin == null ? _page(state, child, sheet: true) : _expandPage(state, child, origin);
        },
      ),
      StatefulShellRoute(
        builder: (_, _, shell) => MainShell(shell: shell),
        navigatorContainerBuilder: (_, shell, children) => _FadingBranches(index: shell.currentIndex, children: children),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/home',
                pageBuilder: (_, state) => _page(state, const HomeScreen()),
                routes: [
                  GoRoute(path: 'budgets', pageBuilder: (_, state) => _page(state, const BudgetsScreen())),
                  GoRoute(path: 'settle', pageBuilder: (_, state) => _page(state, const SettleScreen())),
                  GoRoute(
                    path: 'wallets',
                    pageBuilder: (_, state) => _page(
                      state,
                      WalletsScreen(
                        initialId: int.tryParse(state.uri.queryParameters['id'] ?? ''),
                        sharedOnly: state.uri.queryParameters['filter'] == 'ours',
                      ),
                    ),
                  ),
                  GoRoute(
                    path: 'recap',
                    pageBuilder: (_, state) {
                      final m = DateTime.tryParse('${state.uri.queryParameters['month'] ?? ''}-01');
                      return _page(state, RecapScreen(key: ValueKey(m), month: m));
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/activity',
                pageBuilder: (_, state) => _page(state, ActivityScreen(walletId: int.tryParse(state.uri.queryParameters['wallet'] ?? ''))),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/goals',
                pageBuilder: (_, state) => _page(state, GoalsScreen(openNew: state.uri.queryParameters['new'] != null)),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/feelings',
                pageBuilder: (_, state) => _page(state, const FeelingsScreen()),
                routes: [
                  GoRoute(
                    path: 'check-in',
                    pageBuilder: (_, state) => _page(state, CheckInScreen(initialMood: state.uri.queryParameters['mood'])),
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/us',
                pageBuilder: (_, state) => _page(state, const UsScreen()),
                routes: [
                  GoRoute(path: 'planner', pageBuilder: (_, state) => _page(state, const PlannerScreen())),
                  GoRoute(path: 'talks', pageBuilder: (_, state) => _page(state, const MoneyTalksScreen())),
                  GoRoute(path: 'personalize', pageBuilder: (_, state) => _page(state, const PersonalizeScreen())),
                ],
              ),
            ],
          ),
        ],
      ),
    ],
  );
});

/// The platform's own page: on iOS a Cupertino page you can swipe back
/// from the left edge; on Android a Material page with the predictive-back
/// animation (see the theme's page transitions). [sheet] screens open as a
/// full-screen modal: up from the bottom on iOS, closed with ✕.
Page<void> _page(GoRouterState state, Widget child, {bool sheet = false}) {
  if (isCupertinoPlatform) return CupertinoPage<void>(key: state.pageKey, fullscreenDialog: sheet, child: child);
  return MaterialPage<void>(key: state.pageKey, fullscreenDialog: sheet, child: child);
}

/// Grows the new screen out of [origin] (a tapped row), rounding off as it
/// opens, and shrinks back into it on close. iOS keeps its native page so
/// the edge swipe still goes back.
Page<void> _expandPage(GoRouterState state, Widget child, Rect origin) {
  if (isCupertinoPlatform) return _page(state, child);
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionDuration: Motion.medium + const Duration(milliseconds: 80),
    reverseTransitionDuration: Motion.medium,
    transitionsBuilder: (context, animation, secondary, child) {
      if (Motion.reduced(context)) return child;
      final curved = CurvedAnimation(parent: animation, curve: Motion.emphasized, reverseCurve: Curves.easeInCubic);
      final fade = CurvedAnimation(
        parent: animation,
        curve: const Interval(0, 0.45, curve: Curves.easeOut),
      );
      return AnimatedBuilder(
        animation: curved,
        child: child,
        builder: (context, child) {
          final full = Offset.zero & MediaQuery.sizeOf(context);
          final t = curved.value;
          return FadeTransition(
            opacity: fade,
            child: ClipRRect(clipper: _RectClip(Rect.lerp(origin, full, t)!, 16 * (1 - t)), child: child),
          );
        },
      );
    },
  );
}

class _RectClip extends CustomClipper<RRect> {
  _RectClip(this.rect, this.radius);

  final Rect rect;
  final double radius;

  @override
  RRect getClip(Size size) => RRect.fromRectAndRadius(rect, Radius.circular(radius));

  @override
  bool shouldReclip(_RectClip old) => old.rect != rect || old.radius != radius;
}

/// Crossfades between bottom-nav tabs while keeping each tab's state alive.
class _FadingBranches extends StatelessWidget {
  const _FadingBranches({required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final duration = Motion.reduced(context) ? Duration.zero : Motion.medium;
    return Stack(
      fit: StackFit.expand,
      children: [
        for (var i = 0; i < children.length; i++)
          IgnorePointer(
            ignoring: i != index,
            // The fade must sit outside TickerMode: a muted ticker would freeze
            // the outgoing tab's fade-out and leave it covering the new tab.
            child: AnimatedOpacity(
              opacity: i == index ? 1 : 0,
              duration: duration,
              curve: Motion.curve,
              child: TickerMode(enabled: i == index, child: children[i]),
            ),
          ),
      ],
    );
  }
}
