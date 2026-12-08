import 'package:flutter/foundation.dart';

import '../../l10n/l10n.dart';
import '../../core/analytics.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/motion/motion.dart';
import '../../core/format.dart';
import '../../core/theme/app_icons.dart';
import '../../core/theme/palettes.dart';
import '../../core/widgets/categories.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/goal_banner.dart';
import '../../core/widgets/member_colors.dart';
import '../../core/widgets/nest_ui.dart';
import '../../data/models.dart';
import '../../data/providers.dart';
import 'transfer.dart';
import '../../core/theme/tokens.dart';

class GoalsScreen extends ConsumerStatefulWidget {
  const GoalsScreen({super.key, this.openNew = false});

  /// Open the new-goal sheet on arrival (Home's "Set Goal" tile).
  final bool openNew;

  @override
  ConsumerState<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends ConsumerState<GoalsScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.openNew) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        GoRouter.of(context).go('/goals');
        _openSheet(const _GoalEditor());
      });
    }
  }

  Future<void> _openSheet(Widget sheet) async {
    final changed = await showModalBottomSheet<bool>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (_) => sheet,
    );
    if (changed == true) {
      ref.invalidate(goalsProvider);
      ref.invalidate(plansProvider);
    }
  }

  /// Cancels after a check; the savings are released and Undo restores it.
  Future<void> _cancel(Goal goal) async {
    final ok = await confirmDialog(
      context,
      title: context.l10n.cancelGoalTitle(goal.name),
      message: goal.saved > 0
          ? 'The ${peso(goal.saved)} you saved will be released back to you. You can restore this goal anytime.'
          : 'It will move to Cancelled goals. You can restore it anytime.',
      keepLabel: context.l10n.keepGoal,
      confirmLabel: context.l10n.cancelGoal,
    );
    if (!ok || !mounted) return;
    final repo = ref.read(repositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      await repo.cancelGoal(goal.id);
      invalidateMoney(ref);
      showSnackOn(
        messenger,
        '${goal.name} cancelled',
        actionLabel: l10n.undo,
        onAction: () => repo
            .restoreGoal(goal.id)
            .then((_) => invalidateMoneyIn(container), onError: (Object e) => showSnackOn(messenger, friendlyError(e))),
      );
    } catch (e) {
      showSnackOn(messenger, friendlyError(e));
    }
  }

  /// Choose, take or remove the goal's cover photo.
  Future<void> _changePhoto(Goal goal) async {
    final partner = ref.read(meProvider).partner?.name ?? 'your partner';
    final choice = await showActionSheet<String>(
      context,
      title: 'Cover photo for ${goal.name}',
      footer: 'Only you and $partner can see it. Location data is removed.',
      actions: [
        SheetAction('gallery', icon: AppIcons.photos, label: context.l10n.choosePhoto, tone: Pastel.sky),
        if (!kIsWeb) SheetAction('camera', icon: AppIcons.camera, label: context.l10n.takePhoto, tone: Pastel.lavender),
        if (goal.photoVersion != null) SheetAction('remove', icon: AppIcons.delete, label: context.l10n.removePhoto, destructive: true),
      ],
    );
    if (choice == null || !mounted) return;

    final repo = ref.read(repositoryProvider);
    try {
      if (choice == 'remove') {
        await repo.removeGoalPhoto(goal.id);
        if (mounted) showSnack(context, context.l10n.photoRemoved);
      } else {
        final bytes = await ref.read(photoPickerProvider)(choice == 'camera' ? ImageSource.camera : ImageSource.gallery);
        if (bytes == null || !mounted) return;
        await repo.uploadGoalPhoto(goal.id, bytes, 'photo.jpg');
        if (mounted) showSnack(context, context.l10n.coverPhotoUpdated);
      }
      ref.invalidate(goalsProvider);
      ref.invalidate(plansProvider);
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e));
    }
  }

  /// Edit, cover photo or cancel, from the card's ⋯ button.
  Future<void> _options(Goal goal) async {
    final action = await showActionSheet<VoidCallback>(
      context,
      title: goal.name,
      actions: [
        SheetAction(
          () => _openSheet(_GoalEditor(existing: goal)),
          icon: AppIcons.edit,
          label: context.l10n.editGoal,
          tone: Pastel.sky,
        ),
        SheetAction(
          () => _changePhoto(goal),
          icon: AppIcons.photos,
          label: context.l10n.coverPhoto,
          subtitle: goal.photoVersion == null ? 'Add a photo of what you are saving for' : 'Change or remove it',
          tone: Pastel.lavender,
        ),
        SheetAction(() => _cancel(goal), icon: AppIcons.cancel, label: context.l10n.cancelGoal, destructive: true),
      ],
    );
    if (mounted) action?.call();
  }

  Future<void> _restore(Goal goal) async {
    try {
      await ref.read(repositoryProvider).restoreGoal(goal.id);
      invalidateMoney(ref);
      if (mounted) showSnack(context, '${goal.name} is back');
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final goals = ref.watch(goalsProvider);
    final all = goals.value ?? const <Goal>[];
    final active = [
      for (final g in all)
        if (!g.cancelled) g,
    ];
    final cancelled = [
      for (final g in all)
        if (g.cancelled) g,
    ];

    return Scaffold(
      body: NestBackground(
        child: SafeArea(
          child: Column(
            children: [
              PageHeader(
                context.l10n.ourGoals,
                showBack: false,
                trailing: IconButton(
                  tooltip: context.l10n.newGoal,
                  icon: const Icon(AppIcons.add),
                  onPressed: () => _openSheet(const _GoalEditor()),
                ),
              ),
              Expanded(
                child: switch (goals) {
                  AsyncData(:final value) =>
                    value.isEmpty
                        ? RefreshIndicator.adaptive(
                            onRefresh: () => ref.refresh(goalsProvider.future),
                            child: EmptyState(
                              title: context.l10n.dreamTogether,
                              message: 'A trip, a home, a rainy-day fund. Start a goal and save for it side by side.',
                              actionLabel: context.l10n.addAGoal,
                              onAction: () => _openSheet(const _GoalEditor()),
                            ),
                          )
                        : RefreshIndicator.adaptive(
                            onRefresh: () => ref.refresh(goalsProvider.future),
                            child: ListView(
                              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                              children: [
                                if (active.isNotEmpty) ...[
                                  FadeSlideIn(child: _SavedTogether(active)),
                                  const SizedBox(height: 16),
                                ] else
                                  PairnestCard(
                                    child: Text(context.l10n.noGoalsInProgress, style: TextStyle(color: context.pn.muted, height: 1.4)),
                                  ),
                                for (final (i, goal) in active.indexed) ...[
                                  FadeSlideIn(
                                    index: i + 1,
                                    child: _GoalCard(
                                      goal,
                                      onTap: () => openTransfer(context, ref, goal: goal),
                                      onOptions: () => _options(goal),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                ],
                                // Within thumb reach at the end of the list, as well as the header's +.
                                FadeSlideIn(
                                  index: active.length + 1,
                                  child: _NewGoalCard(onTap: () => _openSheet(const _GoalEditor())),
                                ),
                                if (cancelled.isNotEmpty) ...[const SizedBox(height: 16), _CancelledGoals(cancelled, onRestore: _restore)],
                              ],
                            ),
                          ),
                  AsyncError(:final error) => ErrorRetry(error: error, onRetry: () => ref.invalidate(goalsProvider)),
                  _ => const SkeletonList(cards: 2),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Cancelled goals, folded away at the bottom with a Restore button each.
class _CancelledGoals extends StatefulWidget {
  const _CancelledGoals(this.goals, {required this.onRestore});

  final List<Goal> goals;
  final ValueChanged<Goal> onRestore;

  @override
  State<_CancelledGoals> createState() => _CancelledGoalsState();
}

class _CancelledGoalsState extends State<_CancelledGoals> {
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    return PairnestCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _open = !_open),
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Row(
                children: [
                  Icon(AppIcons.archive, size: 20, color: p.muted),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(context.l10n.cancelledGoals(widget.goals.length), style: const TextStyle(fontWeight: FontWeight.w600)),
                  ),
                  AnimatedRotation(
                    turns: _open ? 0.5 : 0,
                    duration: Motion.fast,
                    child: Icon(AppIcons.chevronDown, color: p.muted),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: Motion.medium,
            curve: Motion.curve,
            alignment: Alignment.topCenter,
            child: _open
                ? Column(
                    children: [
                      for (final g in widget.goals) ...[
                        Divider(height: 1, color: p.border),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: Row(
                            children: [
                              Opacity(opacity: 0.6, child: GoalArt(g.icon, size: 36)),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      g.name,
                                      style: TextStyle(fontWeight: FontWeight.w600, color: p.muted),
                                    ),
                                    Text(
                                      [
                                        if (g.saved > 0) '${peso(g.saved)} released',
                                        if (g.cancelledAt != null) shortDate(g.cancelledAt!),
                                      ].join(' · '),
                                      style: TextStyle(color: p.muted, fontSize: TextSize.caption),
                                    ),
                                  ],
                                ),
                              ),
                              TextButton(onPressed: () => widget.onRestore(g), child: Text(context.l10n.restore)),
                            ],
                          ),
                        ),
                      ],
                    ],
                  )
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

/// Hero summary across all goals.
class _SavedTogether extends StatelessWidget {
  const _SavedTogether(this.goals);

  final List<Goal> goals;

  @override
  Widget build(BuildContext context) {
    final saved = goals.fold<double>(0, (a, g) => a + g.saved);
    final target = goals.fold<double>(0, (a, g) => a + g.target);
    final ratio = target <= 0 ? 0.0 : saved / target;
    const soft = TextStyle(color: NestColors.onHeroSoft, fontSize: TextSize.body);
    return HeroCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.l10n.savedTogether,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: TextSize.title, fontWeight: FontWeight.w600),
                ),
              ),
              HeroPill(label: '${goals.length} ${goals.length == 1 ? 'goal' : 'goals'}', trailing: null, icon: AppIcons.goalsFill),
            ],
          ),
          const SizedBox(height: 8),
          AnimatedAmount(
            saved,
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: Colors.white, fontSize: TextSize.display),
          ),
          const SizedBox(height: 16),
          HeroProgress(ratio),
          const SizedBox(height: 8),
          Text('${(ratio * 100).round()}% of ${peso(target)} across all goals', style: soft),
        ],
      ),
    );
  }
}

class GoalArt extends StatelessWidget {
  const GoalArt(this.icon, {super.key, this.size = 84});

  final String icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    final tint = goalTints[icon] ?? goalTints['star']!;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.24),
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: tint),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -size * 0.12,
            bottom: -size * 0.12,
            child: Icon(goalIcons[icon] ?? AppIcons.starFill, size: size * 0.7, color: Colors.white.withValues(alpha: 0.25)),
          ),
          Center(
            child: Icon(goalIcons[icon] ?? AppIcons.starFill, size: size * 0.46, color: Colors.white),
          ),
        ],
      ),
    );
  }
}

/// "Japan Trip, 42 percent saved, 21,000 pesos of 50,000 pesos".
String goalProgressLabel(Goal goal) {
  final percent = (goal.ratio * 100).clamp(0, 999).round();
  final state = goal.saved >= goal.target ? 'reached' : '$percent percent saved';
  return '${goal.name}, $state, ${spokenPeso(goal.saved)} of ${spokenPeso(goal.target)}';
}

class _GoalCard extends ConsumerWidget {
  const _GoalCard(this.goal, {required this.onTap, required this.onOptions});

  final Goal goal;
  final VoidCallback onTap;
  final VoidCallback onOptions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = context.pn;
    final couple = ref.watch(meProvider).couple;
    final now = ref.watch(nowProvider)();
    final contributors = [
      for (final m in couple?.members ?? const <Member>[])
        if (goal.contributorIds.contains(m.id)) m,
    ];
    final reached = goal.saved >= goal.target;

    return PairnestCard(
      onTap: onTap,
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            label: goalProgressLabel(goal),
            excludeSemantics: true,
            child: Stack(
              children: [
                GoalBanner(goal: goal, height: 96),
                Positioned(top: 8, right: 8, child: _PercentBadge(goal.ratio, reached: reached)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 12, 0, 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(goal.name, style: Theme.of(context).textTheme.titleMedium),
                          if (goal.subtitle.isNotEmpty)
                            Text(
                              goal.subtitle,
                              style: TextStyle(color: p.muted, fontSize: TextSize.caption),
                            ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: context.l10n.optionsFor(goal.name),
                      icon: Icon(AppIcons.more, color: p.muted),
                      onPressed: onOptions,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: peso(goal.saved),
                                style: Theme.of(context).textTheme.headlineSmall?.copyWith(color: p.primaryDeep),
                              ),
                              TextSpan(
                                text: '  of ${peso(goal.target)}',
                                style: TextStyle(color: p.muted, fontSize: TextSize.caption),
                              ),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (contributors.isNotEmpty)
                        CoupleAvatars(
                          names: [for (final m in contributors) m.name],
                          userIds: [for (final m in contributors) m.id],
                          colors: [for (final m in contributors) memberColor(context, couple, m.id)],
                          size: 28,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: SoftProgress(goal.ratio, color: reached ? NestColors.success : null),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Icon(reached ? AppIcons.checkFill : AppIcons.flagFill, size: 16, color: reached ? NestColors.success : p.muted),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        goalPace(goal, now),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: reached ? NestColors.success : p.muted,
                          fontSize: TextSize.caption,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// The next step for a goal: what to set aside each month to make its
/// date, or simply what's left when it has none.
String goalPace(Goal goal, DateTime now) {
  final left = goal.target - goal.saved;
  if (left <= 0) return 'Reached! Nicely done, you two';
  final date = goal.targetDate;
  if (date == null) return '${peso(left)} to go';
  final months = (date.year - now.year) * 12 + date.month - now.month;
  if (months <= 0) return '${peso(left)} to go · target was ${monthLabel(date)}';
  return '${peso((left / months).ceil())}/mo to reach it by ${monthShort(date)}';
}

/// "42%" on a small frosted pill over the goal's banner.
class _PercentBadge extends StatelessWidget {
  const _PercentBadge(this.ratio, {required this.reached});

  final double ratio;
  final bool reached;

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: reached ? NestColors.success : p.surface.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(Radii.pill),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.12), blurRadius: 8, offset: const Offset(0, 2))],
      ),
      child: Text(
        '${(ratio * 100).clamp(0, 999).round()}%',
        style: TextStyle(
          fontSize: TextSize.caption,
          fontWeight: FontWeight.w800,
          color: reached ? Colors.white : p.primaryDeep,
          fontFeatures: tabular,
        ),
      ),
    );
  }
}

/// An outlined card at the end of the list that starts a new goal.
class _NewGoalCard extends StatelessWidget {
  const _NewGoalCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    return PressScale(
      child: Material(
        color: p.soft.withValues(alpha: p.isDark ? 0.5 : 0.35),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(Radii.card),
          side: BorderSide(color: p.primary.withValues(alpha: 0.5), width: 1.5),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const PastelIcon(AppIcons.add, tone: Pastel.sage, size: 44),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        context.l10n.startNewGoal,
                        style: TextStyle(fontWeight: FontWeight.w800, color: p.heading),
                      ),
                      Text(
                        'A trip, a home, a rainy-day fund',
                        style: TextStyle(color: p.muted, fontSize: TextSize.caption),
                      ),
                    ],
                  ),
                ),
                Icon(AppIcons.chevronRight, color: p.muted, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GoalEditor extends ConsumerStatefulWidget {
  const _GoalEditor({this.existing});

  /// Edit this goal instead of creating one (e.g. a starter goal's target).
  final Goal? existing;

  @override
  ConsumerState<_GoalEditor> createState() => _GoalEditorState();
}

class _GoalEditorState extends ConsumerState<_GoalEditor> {
  late final Goal? _existing = widget.existing;
  late final _name = TextEditingController(text: _existing?.name ?? '');
  late final _subtitle = TextEditingController(text: _existing?.subtitle ?? '');
  late final _target = TextEditingController(text: _existing == null ? '' : AmountFormatter.format(_existing.target));
  late String _icon = _existing?.icon ?? 'travel';
  late DateTime? _date = _existing?.targetDate;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _subtitle.dispose();
    _target.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final target = AmountFormatter.parse(_target.text) ?? 0;
    if (_name.text.trim().isEmpty || target <= 0) {
      showSnack(context, context.l10n.goalNeedsNameAndTarget);
      return;
    }
    setState(() => _busy = true);
    try {
      final repo = ref.read(repositoryProvider);
      final existing = _existing;
      if (existing == null) {
        await repo.addGoal(name: _name.text.trim(), subtitle: _subtitle.text.trim(), icon: _icon, target: target, targetDate: _date);
        ref.read(funnelProvider).reached(AnalyticsEvent.firstGoal);
      } else {
        await repo.updateGoal(
          existing.id,
          name: _name.text.trim(),
          subtitle: _subtitle.text.trim(),
          icon: _icon,
          target: target,
          targetDate: _date,
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        showSnack(context, friendlyError(e));
      }
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await pickDate(
      context,
      initial: _date ?? DateTime(now.year + 1, now.month, now.day),
      first: DateUtils.dateOnly(now),
      last: DateTime(now.year + 30),
    );
    if (picked != null) setState(() => _date = picked);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    final now = DateTime.now();
    final inSix = DateTime(now.year, now.month + 6, now.day);
    final inYear = DateTime(now.year + 1, now.month, now.day);
    final custom = _date != null && !DateUtils.isSameDay(_date, inSix) && !DateUtils.isSameDay(_date, inYear);
    return SheetScaffold(
      title: _existing == null ? context.l10n.newGoal : context.l10n.editGoal,
      action: FilledButton(
        onPressed: _busy ? null : _save,
        child: Text(_existing == null ? context.l10n.createGoal : context.l10n.saveChanges),
      ),
      children: [
        FieldLabel(context.l10n.pickALook),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final icon in goalIcons.keys)
              Semantics(
                button: true,
                selected: icon == _icon,
                label: icon,
                child: GestureDetector(
                  onTap: () {
                    if (icon != _icon) Haptics.selection();
                    setState(() => _icon = icon);
                  },
                  child: SelectPop(
                    selected: icon == _icon,
                    child: AnimatedContainer(
                      duration: Motion.durationOf(context, Motion.fast),
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(Radii.tile),
                        border: Border.all(color: icon == _icon ? p.primaryDeep : Colors.transparent, width: 2),
                        boxShadow: icon == _icon
                            ? [BoxShadow(color: p.primaryDeep.withValues(alpha: 0.2), blurRadius: 12, offset: const Offset(0, 4))]
                            : const [],
                      ),
                      child: GoalArt(icon, size: 48),
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 24),
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(labelText: context.l10n.goalName, hintText: context.l10n.goalNameExample),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _subtitle,
          decoration: InputDecoration(labelText: context.l10n.descriptionOptional, hintText: context.l10n.descriptionExample),
        ),
        const SizedBox(height: 16),
        AmountInput(controller: _target, label: context.l10n.target, size: TextSize.display),
        const SizedBox(height: 24),
        FieldLabel(context.l10n.reachItBy),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            ChoiceChip(
              showCheckmark: false,
              label: Text(context.l10n.noDate),
              selected: _date == null,
              onSelected: (_) => setState(() => _date = null),
            ),
            ChoiceChip(
              showCheckmark: false,
              label: Text(context.l10n.inSixMonths),
              selected: _date != null && DateUtils.isSameDay(_date, inSix),
              onSelected: (_) => setState(() => _date = inSix),
            ),
            ChoiceChip(
              showCheckmark: false,
              label: Text(context.l10n.inAYear),
              selected: _date != null && DateUtils.isSameDay(_date, inYear),
              onSelected: (_) => setState(() => _date = inYear),
            ),
            ChoiceChip(
              showCheckmark: false,
              avatar: Icon(AppIcons.calendar, size: 18, color: custom ? p.primaryDeep : p.muted),
              label: Text(custom ? longDate(_date!) : context.l10n.pickADate),
              selected: custom,
              onSelected: (_) => _pickDate(),
            ),
          ],
        ),
      ],
    );
  }
}
