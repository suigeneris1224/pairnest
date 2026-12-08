import 'package:flutter/material.dart';

import '../../core/analytics.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/format.dart';
import '../../core/mascot/mascot.dart';
import '../../core/motion/motion.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/palettes.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/nest_ui.dart';
import '../../data/providers.dart';
import '../theme_select/theme_select_screen.dart';
import 'onboarding_frame.dart';

/// The end of setup, and its high point: what the answers turned into, and
/// the nest's colours. Someone who joined a partner's nest gets a welcome
/// instead, keeping the theme their partner chose.
class ReadyScreen extends ConsumerStatefulWidget {
  const ReadyScreen({super.key});

  @override
  ConsumerState<ReadyScreen> createState() => _ReadyScreenState();
}

class _ReadyScreenState extends ConsumerState<ReadyScreen> {
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    Haptics.success();
  }

  Future<void> _done({required bool joined}) async {
    setState(() => _busy = true);
    try {
      if (!joined) await ref.read(themeProvider.notifier).select(ref.read(themeProvider).id, share: true);
      ref.read(themeChosenProvider.notifier).set();
      ref.read(funnelProvider).reached(AnalyticsEvent.onboardingComplete);
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    final me = ref.watch(sessionProvider).value;
    final partner = me?.partner;
    // Joined someone else's nest: they're already in it.
    final joined = partner != null;
    final goals = ref.watch(goalsProvider).value ?? const [];
    final budget = ref.watch(dashboardProvider).value?.budget.total ?? 0;
    final theme = ref.watch(themeProvider);

    return OnboardingFrame(
      body: OnboardingBody(
        center: true,
        hero: const MascotPair(width: 180, animate: true, playOnMount: MascotReaction.celebrate),
        title: joined ? "Welcome to ${partner.name}'s nest" : 'Your nest is ready',
        subtitle: joined
            ? 'You and ${partner.name} now share budgets, goals and check-ins.'
            : 'Here\'s what we set up from your answers. You can change all of it later.',
        children: [
          if (!joined && (goals.isNotEmpty || budget > 0)) ...[
            PairnestCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (budget > 0) _Line(icon: AppIcons.budget, tone: Pastel.sage, text: 'Monthly budget', trailing: peso(budget)),
                  for (final g in goals) _Line(icon: AppIcons.goalsFill, tone: Pastel.lavender, text: g.name, trailing: 'Goal'),
                ],
              ),
            ),
            const SizedBox(height: Space.xl),
          ],
          if (!joined) ...[
            const FieldLabel('Pick your colours'),
            PaletteGrid(selectedId: theme.id, onSelect: (id) => ref.read(themeProvider.notifier).select(id), shrinkWrap: true),
            const SizedBox(height: Space.sm),
            Text(
              'Your partner will see the same theme.',
              textAlign: TextAlign.center,
              style: TextStyle(color: p.muted, fontSize: TextSize.caption),
            ),
          ],
        ],
      ),
      actions: OnboardingActions(
        primary: FilledButton(
          onPressed: _busy ? null : () => _done(joined: joined),
          child: const Text('Go to our nest'),
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.icon, required this.tone, required this.text, required this.trailing});

  final IconData icon;
  final Pastel tone;
  final String text;
  final String trailing;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: Space.xs),
    child: Row(
      children: [
        PastelIcon(icon, tone: tone, size: 36),
        const SizedBox(width: Space.md),
        Expanded(
          child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
        ),
        Text(trailing, style: TextStyle(color: context.pn.muted)),
      ],
    ),
  );
}
