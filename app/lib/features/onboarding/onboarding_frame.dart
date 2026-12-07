import 'package:flutter/material.dart';

import '../../core/motion/motion.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/palettes.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/nest_ui.dart';

/// The top of every setup step: back chevron, one progress bar, and an
/// optional Skip, where iOS and Android both put them.
class OnboardingTopBar extends StatelessWidget {
  const OnboardingTopBar({super.key, this.progress, this.onBack, this.onSkip});

  /// 0–1, or null to hide the bar.
  final double? progress;
  final VoidCallback? onBack;
  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    return SizedBox(
      height: 56,
      child: Row(
        children: [
          SizedBox(
            width: 56,
            child: onBack == null ? null : IconButton(tooltip: 'Back', icon: const Icon(AppIcons.back), onPressed: onBack),
          ),
          Expanded(
            child: progress == null
                ? const SizedBox.shrink()
                : Semantics(
                    label: 'Step progress',
                    value: '${(progress! * 100).round()} percent',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: TweenAnimationBuilder<double>(
                        tween: Tween(end: progress),
                        duration: Motion.durationOf(context, Motion.medium),
                        curve: Motion.curve,
                        builder: (context, v, _) =>
                            LinearProgressIndicator(value: v, minHeight: 6, backgroundColor: p.border, color: p.primaryDeep),
                      ),
                    ),
                  ),
          ),
          SizedBox(
            width: 72,
            child: onSkip == null ? null : TextButton(onPressed: onSkip, child: const Text('Skip', maxLines: 1)),
          ),
        ],
      ),
    );
  }
}

/// A step's title, helper line and controls, scrolling above the keyboard.
class OnboardingBody extends StatelessWidget {
  const OnboardingBody({super.key, required this.title, this.subtitle, this.hero, required this.children, this.center = false});

  final String title;
  final String? subtitle;

  /// Above the title, e.g. the mascot.
  final Widget? hero;
  final List<Widget> children;

  /// Centre the title block (one-off screens rather than questions).
  final bool center;

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    final align = center ? TextAlign.center : TextAlign.start;
    return ListView(
      padding: const EdgeInsets.fromLTRB(Space.xl, Space.sm, Space.xl, Space.lg),
      children: [
        if (hero != null) ...[Center(child: hero), const SizedBox(height: Space.lg)],
        FadeSlideIn(
          child: Text(
            title,
            textAlign: align,
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: p.heading),
          ),
        ),
        if (subtitle != null) ...[
          const SizedBox(height: Space.sm),
          Text(
            subtitle!,
            textAlign: align,
            style: TextStyle(color: p.muted, height: 1.45),
          ),
        ],
        const SizedBox(height: Space.xl),
        ...children,
      ],
    );
  }
}

/// The sticky bottom of a step: a full-width primary action, optionally a
/// quieter one under it.
class OnboardingActions extends StatelessWidget {
  const OnboardingActions({super.key, required this.primary, this.secondary});

  final Widget primary;
  final Widget? secondary;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(Space.xl, Space.sm, Space.xl, Space.lg),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        primary,
        if (secondary != null) ...[const SizedBox(height: Space.xs), secondary!],
      ],
    ),
  );
}

/// A whole one-screen setup step: top bar, body, sticky actions.
class OnboardingFrame extends StatelessWidget {
  const OnboardingFrame({super.key, this.top, required this.body, required this.actions});

  final OnboardingTopBar? top;
  final Widget body;
  final OnboardingActions actions;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: NestBackground(
      child: SafeArea(
        child: Column(
          children: [
            top ?? const SizedBox(height: Space.lg),
            Expanded(child: body),
            actions,
          ],
        ),
      ),
    ),
  );
}
