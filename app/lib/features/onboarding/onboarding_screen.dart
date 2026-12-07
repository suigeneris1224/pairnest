import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/format.dart';
import '../../core/mascot/brand_logo.dart';
import '../../core/mascot/mascot.dart';
import '../../core/motion/motion.dart';
import '../../core/onboarding_options.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/palettes.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/nest_ui.dart';
import '../../data/mock_repository.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import '../goals/goals_screen.dart';
import 'onboarding_frame.dart';

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: NestBackground(child: Center(child: BrandLogo(width: 240, animateIn: true))),
    );
  }
}

/// Starting a nest, or joining a partner's.
enum _Path { start, join }

/// Welcome, then a short path: the one starting the nest answers a few
/// questions that become starter goals and the first budget; the one
/// joining only gives a name and the invite code. No email, no password.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  PageController _controller = PageController();
  final _name = TextEditingController();
  final _partner = TextEditingController();
  final _budget = TextEditingController();
  final _code = TextEditingController();
  _Path _path = _Path.start;
  int _page = 0;
  String? _stage;
  final _financial = <String>{};
  final _family = <String>{};
  String? _style;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    for (final c in [_name, _code, _budget]) {
      c.addListener(() => setState(() {}));
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    for (final c in [_name, _partner, _budget, _code]) {
      c.dispose();
    }
    super.dispose();
  }

  /// Steps after Welcome on the chosen path.
  int get _steps => _path == _Path.start ? 6 : 2;
  bool get _last => _page == _steps;

  /// Welcome sits outside the steps' pager, so the step chrome appearing
  /// can't resize the pager mid-slide.
  void _go(int page) {
    FocusScope.of(context).unfocus();
    if (page == 0 || _page == 0) {
      final old = _controller;
      _controller = PageController(initialPage: page == 0 ? 0 : page - 1);
      WidgetsBinding.instance.addPostFrameCallback((_) => old.dispose());
      setState(() => _page = page);
      return;
    }
    _controller.animateToPage(page - 1, duration: Motion.reduced(context) ? Duration.zero : Motion.slow, curve: Motion.emphasized);
  }

  void _choose(_Path path) {
    setState(() => _path = path);
    _go(1);
  }

  /// Whether the primary button is ready on this step.
  bool get _canContinue => switch ((_path, _page)) {
    (_, 1) => _name.text.trim().isNotEmpty,
    (_Path.join, 2) => _code.text.length == 6,
    _ => true,
  };

  /// Optional steps offer Skip at the top right.
  bool get _optional => _path == _Path.start && _page >= 2;

  void _skip() {
    switch (_page) {
      case 3:
        _financial.clear();
      case 4:
        _family.clear();
      case 5:
        _style = null;
      case 6:
        _budget.clear();
    }
    setState(() {});
    _next();
  }

  void _next() => _last ? (_path == _Path.start ? _create() : _join()) : _go(_page + 1);

  OnboardingProfile get _profile => OnboardingProfile(
    partnerName: _partner.text.trim().isEmpty ? null : _partner.text.trim(),
    stage: _stage,
    financialGoals: [
      for (final o in financialGoalOptions)
        if (_financial.contains(o.key)) o.key,
    ],
    familyGoals: [
      for (final o in familyGoalOptions)
        if (_family.contains(o.key)) o.key,
    ],
    moneyStyle: _style,
    monthlyBudget: _budget.text.isEmpty ? null : AmountFormatter.parse(_budget.text),
  );

  /// Makes the account and the nest. The router moves on to the recovery key
  /// as soon as the account exists, so nothing here may touch the widget
  /// after the first await.
  Future<void> _create() async {
    final session = ref.read(sessionProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    ref.read(onboardedProvider.notifier).set();
    try {
      await session.start(_name.text, _profile);
      await session.createNest();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyError(e))));
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Makes the account and joins the partner's nest. If the code is wrong,
  /// the account still exists and the Pair screen asks for it again.
  Future<void> _join() async {
    final session = ref.read(sessionProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    final code = _code.text;
    setState(() => _busy = true);
    ref.read(onboardedProvider.notifier).set();
    try {
      await session.start(_name.text, const OnboardingProfile());
      await session.joinNest(code);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(friendlyError(e))));
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _demo() async {
    setState(() => _busy = true);
    ref.read(onboardedProvider.notifier).set();
    try {
      await ref.read(sessionProvider.notifier).recover(MockRepository.demoKey);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  List<Widget> get _pages => [
    OnboardingBody(
      title: "Hi! What's your name?",
      subtitle: 'A first name or nickname is perfect. No email, no password.',
      children: [
        TextField(
          controller: _name,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          maxLength: 40,
          onSubmitted: (_) => _canContinue ? _next() : null,
          decoration: const InputDecoration(labelText: 'What should we call you?', counterText: ''),
        ),
      ],
    ),
    if (_path == _Path.join)
      OnboardingBody(
        title: 'Enter the invite code',
        subtitle: "Your partner can find it on their phone in Us. It's 6 letters and numbers.",
        children: [CodeInput(controller: _code, onCompleted: (_) {})],
      )
    else ...[
      OnboardingBody(
        title: 'And your partner?',
        subtitle: "We'll use their name around the app until they join.",
        children: [
          TextField(
            controller: _partner,
            textCapitalization: TextCapitalization.words,
            maxLength: 40,
            decoration: const InputDecoration(labelText: "Your partner's name", counterText: ''),
          ),
          const SizedBox(height: Space.xl),
          const FieldLabel('Where are you two?'),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              for (final e in relationshipStages.entries)
                ChoiceChip(label: Text(e.value), selected: _stage == e.key, onSelected: (on) => setState(() => _stage = on ? e.key : null)),
            ],
          ),
        ],
      ),
      OnboardingBody(
        title: 'What are you saving for?',
        subtitle: "Pick any. We'll start a savings goal for each, and you can change targets later.",
        children: [_GoalGrid(financialGoalOptions, selected: _financial, onToggle: _toggle(_financial))],
      ),
      OnboardingBody(
        title: 'Any family plans ahead?',
        subtitle: 'Totally optional, and it stays between you two.',
        children: [_GoalGrid(familyGoalOptions, selected: _family, onToggle: _toggle(_family))],
      ),
      OnboardingBody(
        title: 'How do you handle money?',
        subtitle: "There's no right answer. It just helps us set things up.",
        children: [
          for (final e in moneyStyles.entries) ...[
            _StyleCard(
              title: e.value.$1,
              subtitle: e.value.$2,
              selected: _style == e.key,
              onTap: () => setState(() => _style = _style == e.key ? null : e.key),
            ),
            const SizedBox(height: Space.md),
          ],
        ],
      ),
      OnboardingBody(
        title: 'A monthly budget together?',
        subtitle: "Roughly what you two spend in a month. We'll set up your first budget; change it anytime.",
        children: [
          AmountInput(controller: _budget, label: 'Monthly shared budget', size: TextSize.display),
          const SizedBox(height: Space.lg),
          Wrap(
            spacing: Space.sm,
            runSpacing: Space.sm,
            children: [
              for (final v in const [20000.0, 30000.0, 50000.0])
                ChoiceChip(
                  label: Text(peso(v)),
                  selected: AmountFormatter.parse(_budget.text) == v,
                  onSelected: (_) => setState(() => _budget.text = AmountFormatter.format(v)),
                ),
            ],
          ),
          const SizedBox(height: Space.xl),
          Row(
            children: [
              Icon(AppIcons.lock, size: 18, color: context.pn.muted),
              const SizedBox(width: Space.sm),
              Expanded(
                child: Text(
                  'No email, no password, no bank details. Just you two.',
                  style: TextStyle(color: context.pn.muted, fontSize: TextSize.caption),
                ),
              ),
            ],
          ),
        ],
      ),
    ],
  ];

  @override
  Widget build(BuildContext context) {
    final steps = Column(
      key: ValueKey(_path),
      children: [
        OnboardingTopBar(
          progress: _page / _steps,
          onBack: _busy ? null : () => _go(_page - 1),
          onSkip: _optional && !_last && !_busy ? _skip : null,
        ),
        Expanded(
          child: PageView(
            controller: _controller,
            physics: const NeverScrollableScrollPhysics(),
            onPageChanged: (i) => setState(() => _page = i + 1),
            children: _pages,
          ),
        ),
        OnboardingActions(
          primary: FilledButton(
            onPressed: _busy || !_canContinue ? null : _next,
            child: _busy
                ? const SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.5))
                : Text(
                    _last ? (_path == _Path.start ? 'Create our nest' : 'Join nest') : 'Continue',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
          ),
        ),
      ],
    );
    return Scaffold(
      body: NestBackground(
        child: SafeArea(
          child: AnimatedSwitcher(
            duration: Motion.durationOf(context, Motion.medium),
            switchInCurve: Motion.curve,
            child: _page == 0
                ? _Welcome(busy: _busy, onStart: () => _choose(_Path.start), onJoin: () => _choose(_Path.join), onDemo: _demo)
                : steps,
          ),
        ),
      ),
    );
  }

  ValueChanged<String> _toggle(Set<String> set) =>
      (key) => setState(() => set.contains(key) ? set.remove(key) : set.add(key));
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.busy, required this.onStart, required this.onJoin, required this.onDemo});

  final bool busy;
  final VoidCallback onStart;
  final VoidCallback onJoin;
  final VoidCallback onDemo;

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    final text = Theme.of(context).textTheme;
    return LayoutBuilder(
      builder: (context, c) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(Space.xl, Space.xl, Space.xl, Space.lg),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: c.maxHeight - Space.xl - Space.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const FadeSlideIn(child: Center(child: MascotPair(width: 200, animate: true))),
              const SizedBox(height: Space.xl),
              FadeSlideIn(
                index: 2,
                child: Text(
                  'Better money,\nhappier together.',
                  textAlign: TextAlign.center,
                  style: text.headlineMedium?.copyWith(color: p.primaryDeep, height: 1.15),
                ),
              ),
              const SizedBox(height: Space.xl),
              for (final (i, (icon, tone, line)) in const [
                (AppIcons.budget, Pastel.sage, 'One shared budget across both your wallets'),
                (AppIcons.goalsFill, Pastel.lavender, 'Save for goals side by side'),
                (AppIcons.heartFill, Pastel.peach, 'Money talks without the awkwardness'),
              ].indexed)
                FadeSlideIn(
                  index: 3 + i,
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: Space.md),
                    child: Row(
                      children: [
                        PastelIcon(icon, tone: tone, size: 40),
                        const SizedBox(width: Space.md),
                        Expanded(child: Text(line, style: text.bodyLarge)),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: Space.lg),
              FilledButton(onPressed: busy ? null : onStart, child: const Text('Start our nest')),
              const SizedBox(height: Space.sm),
              OutlinedButton(onPressed: busy ? null : onJoin, child: const Text('I have an invite code')),
              const SizedBox(height: Space.xs),
              TextButton(onPressed: busy ? null : () => context.go('/restore'), child: const Text('I already have a nest')),
              if (apiUrl.isEmpty) TextButton(onPressed: busy ? null : onDemo, child: const Text('Explore the demo nest')),
            ],
          ),
        ),
      ),
    );
  }
}

class _GoalGrid extends StatelessWidget {
  const _GoalGrid(this.options, {required this.selected, required this.onToggle});

  final List<GoalOption> options;
  final Set<String> selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, c) {
        // Two per row: the gap must come out of the width, or they wrap one by one.
        final width = (c.maxWidth - Space.md) / 2;
        return Wrap(
          spacing: Space.md,
          runSpacing: Space.md,
          children: [
            for (final o in options)
              SizedBox(
                width: width,
                child: _GoalTile(o, selected: selected.contains(o.key), onTap: () => onToggle(o.key)),
              ),
          ],
        );
      },
    );
  }
}

class _GoalTile extends StatelessWidget {
  const _GoalTile(this.option, {required this.selected, required this.onTap});

  final GoalOption option;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    return Material(
      color: selected ? Pastel.sage.background(p) : p.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: Motion.fast,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? p.primary : p.border, width: selected ? 1.5 : 1),
          ),
          // Icon above the label, so long words get the tile's full width.
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GoalArt(option.icon, size: 36),
                  const Spacer(),
                  AnimatedOpacity(
                    opacity: selected ? 1 : 0,
                    duration: Motion.fast,
                    child: Icon(AppIcons.checkFill, size: 20, color: p.primary),
                  ),
                ],
              ),
              const SizedBox(height: Space.sm),
              Text(
                option.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: TextSize.body),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StyleCard extends StatelessWidget {
  const _StyleCard({required this.title, required this.subtitle, required this.selected, required this.onTap});

  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    return Material(
      color: selected ? Pastel.sage.background(p) : p.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? p.primary : p.border, width: selected ? 1.5 : 1),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(color: p.muted, fontSize: TextSize.caption),
                    ),
                  ],
                ),
              ),
              Icon(selected ? AppIcons.radioOn : AppIcons.circle, color: selected ? p.primary : p.muted),
            ],
          ),
        ),
      ),
    );
  }
}
