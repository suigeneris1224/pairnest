import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_icons.dart';
import '../../core/widgets/nest_ui.dart';
import '../../core/motion/motion.dart';
import '../../core/format.dart';
import '../../core/mascot/mascot_controller.dart';
import '../../core/theme/palettes.dart';
import '../../core/theme/tokens.dart';
import '../expense/add_transaction_screen.dart';
import '../../core/widgets/common.dart';
import '../../data/models.dart';
import '../../core/widgets/categories.dart';
import '../../core/widgets/wallet_brands.dart';
import '../../core/widgets/bank_card.dart';
import '../../data/providers.dart';
import 'txn_filter.dart';
import 'txn_tile.dart';

/// Transaction history with month switcher and search.
class ActivityScreen extends ConsumerStatefulWidget {
  const ActivityScreen({super.key, this.walletId});

  /// Opens filtered to this wallet, e.g. from its card's "See all".
  final int? walletId;

  @override
  ConsumerState<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends ConsumerState<ActivityScreen> {
  DateTime _month = monthStart(DateTime.now());

  /// A custom period instead of [_month].
  DateTimeRange? _range;
  String _query = '';
  late TxnFilter _filter = widget.walletId == null ? TxnFilter.none : TxnFilter(wallets: {widget.walletId!});
  Timer? _debounce;

  /// The last list shown, kept on screen (dimmed) while the next period loads.
  List<Txn>? _lastShown;

  /// -1 going back a month, 1 going forward: which way the label slides.
  int _direction = 0;

  void _shiftMonth(int by) => setState(() {
    _direction = by;
    _month = DateTime(_month.year, _month.month + by);
  });

  @override
  void didUpdateWidget(ActivityScreen old) {
    super.didUpdateWidget(old);
    // The tab stays alive, so a new ?wallet= arrives here rather than in a new state.
    if (widget.walletId != null && widget.walletId != old.walletId) {
      _filter = TxnFilter(wallets: {widget.walletId!});
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  void _search(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), () => setState(() => _query = value));
  }

  /// Deletes right away and offers Undo, which adds the transaction back.
  Future<void> _delete(Txn txn) async {
    final repo = ref.read(repositoryProvider);
    try {
      await repo.deleteTransaction(txn.id);
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e));
      return;
    } finally {
      invalidateMoney(ref);
    }
    if (!mounted) return;
    showSnack(
      context,
      '"${txn.title}" deleted',
      actionLabel: 'Undo',
      onAction: () async {
        try {
          // A transfer comes back by moving the money into its goal again.
          if (txn.isTransfer && txn.goalId != null) {
            await repo.contribute(txn.goalId!, txn.amount);
          } else {
            await repo.addTransaction(TxnDraft.fromTxn(txn));
          }
          if (mounted) invalidateMoney(ref);
        } catch (e) {
          if (mounted) showSnack(context, friendlyError(e));
        }
      },
    );
  }

  FutureProvider<List<Txn>> get _source {
    final range = _range;
    return range == null ? transactionsProvider((_month, _query)) : transactionsRangeProvider((range.start, range.end, _query));
  }

  Future<void> _pickRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1, 12, 31),
      initialDateRange: _range ?? DateTimeRange(start: _month, end: DateTime(_month.year, _month.month + 1, 0)),
    );
    if (picked == null) return;
    if (picked.end.difference(picked.start).inDays > 366) {
      if (mounted) showSnack(context, 'Pick a range of a year or less.');
      return;
    }
    setState(() => _range = picked);
  }

  Future<void> _openFilters(List<Txn> base) async {
    final picked = await showModalBottomSheet<TxnFilter>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (_) => _FilterSheet(initial: _filter, base: base),
    );
    if (picked != null) setState(() => _filter = picked);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    final me = ref.watch(meProvider);
    final walletNames = {for (final w in ref.watch(walletsProvider).value ?? const <Wallet>[]) w.id: w.name};
    final txns = ref.watch(_source);
    // Remember the list on screen, to keep showing it while the next period loads.
    if (txns case AsyncData(:final value)) _lastShown = value;
    final range = _range;

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        onPressed: () => context.push('/add'),
        backgroundColor: p.primaryDeep,
        foregroundColor: p.onPrimary,
        shape: const CircleBorder(),
        tooltip: 'Add transaction',
        child: const Icon(AppIcons.add),
      ),
      body: NestBackground(
        child: SafeArea(
          child: Column(
            children: [
              const PageHeader('Activity', showBack: false),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: range == null
                          ? [
                              IconButton(
                                tooltip: 'Previous month',
                                icon: const Icon(AppIcons.chevronLeft),
                                onPressed: () => _shiftMonth(-1),
                              ),
                              Flexible(
                                child: ClipRect(
                                  child: AnimatedSwap(
                                    swapKey: _month,
                                    direction: _direction,
                                    child: Text(
                                      monthLabel(_month),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Next month',
                                icon: const Icon(AppIcons.chevronRight),
                                onPressed: () => _shiftMonth(1),
                              ),
                              IconButton(
                                tooltip: 'Pick dates',
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(AppIcons.dateRange),
                                onPressed: _pickRange,
                              ),
                              IconButton(
                                tooltip: 'Monthly recap',
                                visualDensity: VisualDensity.compact,
                                icon: const Icon(AppIcons.sparkle),
                                onPressed: () => context.go('/home/recap?month=${monthKey(_month)}'),
                              ),
                            ]
                          : [
                              IconButton(tooltip: 'Pick dates', icon: const Icon(AppIcons.dateRange), onPressed: _pickRange),
                              Text(_rangeLabel(range), style: const TextStyle(fontWeight: FontWeight.w700)),
                              IconButton(
                                tooltip: 'Back to months',
                                icon: const Icon(AppIcons.close),
                                onPressed: () => setState(() => _range = null),
                              ),
                            ],
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            onChanged: _search,
                            decoration: InputDecoration(
                              hintText: 'Search transactions',
                              prefixIcon: Icon(AppIcons.search, color: p.muted),
                              isDense: true,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filledTonal(
                          tooltip: 'Filters',
                          onPressed: () => _openFilters(txns.value ?? const []),
                          icon: Badge(
                            isLabelVisible: _filter.isActive,
                            label: Text('${_filter.activeCount}'),
                            child: const Icon(AppIcons.tune),
                          ),
                        ),
                      ],
                    ),
                    AnimatedSize(
                      duration: Motion.durationOf(context, Motion.medium),
                      curve: Motion.curve,
                      alignment: Alignment.topCenter,
                      child: _ActiveFilters(
                        filter: _filter,
                        walletNames: walletNames,
                        partnerName: me.partner?.name ?? 'partner',
                        onChanged: (f) => setState(() => _filter = f),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: switch ((txns, _lastShown)) {
                  (AsyncError(:final error), _) => ErrorRetry(error: error, onRetry: () => ref.invalidate(_source)),
                  // One tree for loaded and loading: while another period loads, the last
                  // list stays (dimmed) and keeps its state, so totals glide to the new ones.
                  (_, final shown?) => RefreshIndicator(
                    onRefresh: () {
                      invalidateMoney(ref);
                      return ref.refresh(_source.future);
                    },
                    child: AnimatedOpacity(
                      opacity: txns.hasValue ? 1 : 0.45,
                      duration: Motion.durationOf(context, Motion.fast),
                      child: IgnorePointer(ignoring: !txns.hasValue, child: _results(shown, me.user.id, walletNames)),
                    ),
                  ),
                  _ => const SkeletonList(),
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _results(List<Txn> value, int myId, Map<int, String> walletNames) {
    final range = _range;
    return switch (_filter.apply(value, myId)) {
      final shown when shown.isEmpty && value.isNotEmpty => EmptyState(
        title: 'No matches',
        message: 'Nothing fits these filters.',
        actionLabel: 'Clear filters',
        onAction: () => setState(() => _filter = TxnFilter.none),
      ),
      final shown when shown.isNotEmpty => _GroupedList(
        shown,
        walletNames: walletNames,
        filtered: _filter.isActive || range != null || _query.isNotEmpty,
        // Transfers aren't editable; their goal is where they live.
        onEdit: (t, origin) => t.isTransfer || t.isRelease
            ? context.go('/goals')
            : t.isMove
            ? context.go('/home/wallets?id=${t.toWalletId}')
            : context.push('/add', extra: TxnEditArgs(t, origin: origin)),
        onDelete: _delete,
      ),
      _ => EmptyState(
        title: _query.isNotEmpty
            ? 'No matches'
            : range != null
            ? 'Nothing in these dates'
            : 'No transactions this month',
        message: _query.isNotEmpty
            ? 'Nothing in ${range == null ? monthLabel(_month) : _rangeLabel(range)} matches "$_query".'
            : 'Log what you spend and earn, and you will both see it here.',
        actionLabel: _query.isEmpty ? 'Add expense' : null,
        onAction: _query.isEmpty ? () => context.push('/add') : null,
        mood: _query.isEmpty && range == null ? MascotMood.curious : MascotMood.idle,
      ),
    };
  }
}

String _rangeLabel(DateTimeRange r) => '${shortDate(r.start)} – ${shortDate(r.end)}';

class _GroupedList extends StatefulWidget {
  const _GroupedList(this.txns, {required this.onEdit, required this.onDelete, this.filtered = false, this.walletNames = const {}});

  final List<Txn> txns;
  final Map<int, String> walletNames;

  /// Showing a search, filter or custom range rather than the whole month.
  final bool filtered;

  /// With the row's place on screen, for the editor to grow out of.
  final void Function(Txn txn, Rect? origin) onEdit;
  final ValueChanged<Txn> onDelete;

  @override
  State<_GroupedList> createState() => _GroupedListState();
}

class _GroupedListState extends State<_GroupedList> {
  /// Rows built this soon after new results arrive animate in; rows
  /// scrolled into view later just appear, so scrolling stays calm.
  DateTime _shownAt = DateTime.now();

  @override
  void didUpdateWidget(_GroupedList old) {
    super.didUpdateWidget(old);
    if (!identical(old.txns, widget.txns)) _shownAt = DateTime.now();
  }

  bool get _entering => DateTime.now().difference(_shownAt) < const Duration(milliseconds: 500);

  static Rect? _originOf(BuildContext context) {
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    final txns = widget.txns;
    final walletNames = widget.walletNames;
    final filtered = widget.filtered;
    final income = txns.where((t) => t.isIncome).fold<double>(0, (a, t) => a + t.amount);
    final expense = txns.where((t) => t.isExpense).fold<double>(0, (a, t) => a + t.amount);
    final byDay = <String, List<Txn>>{};
    for (final t in txns) {
      byDay.putIfAbsent(longDate(t.occurredOn), () => []).add(t);
    }

    final days = byDay.entries.toList();
    // Built lazily, a day at a time: a month or range can hold hundreds of rows.
    final items = <Widget Function()>[
      () => FadeSlideIn(
        child: HeroCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: _HeroFigure('Money in', income, AppIcons.moneyIn)),
                  Expanded(child: _HeroFigure('Money out', expense, AppIcons.moneyOut)),
                ],
              ),
              const SizedBox(height: 14),
              HeroProgress(income <= 0 ? (expense > 0 ? 1 : 0) : expense / income),
              const SizedBox(height: 8),
              Text(
                income >= expense
                    ? '${peso(income - expense)} left over ${filtered ? 'in these results' : 'this month'}'
                    : '${peso(expense - income)} more out than in',
                style: const TextStyle(color: NestColors.onHeroSoft, fontSize: 12.5),
              ),
            ],
          ),
        ),
      ),
      () => Padding(
        padding: const EdgeInsets.fromLTRB(4, 14, 4, 0),
        child: Text(
          '${txns.length} ${txns.length == 1 ? 'transaction' : 'transactions'} · ${peso(expense)} out',
          style: TextStyle(color: p.muted, fontSize: 12.5, fontWeight: FontWeight.w600),
        ),
      ),
      for (final (i, entry) in days.indexed)
        () => Column(
          // Keyed by day, so a new month's days enter fresh.
          key: ValueKey(entry.key),
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 18, 0, 6),
              child: Text(
                entry.key,
                style: TextStyle(color: p.muted, fontWeight: FontWeight.w600, fontSize: 12),
              ),
            ),
            FadeSlideIn(
              index: i,
              animate: _entering,
              child: PairnestCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                child: Column(
                  children: [
                    for (final t in entry.value)
                      _SwipeToDelete(
                        key: ValueKey('txn-${t.id}'),
                        // A release is undone by restoring its goal, not by deleting it.
                        enabled: !t.isRelease,
                        onDelete: () => widget.onDelete(t),
                        child: Builder(
                          builder: (row) => TxnTile(
                            t,
                            walletName: walletNames[t.walletId],
                            onTap: () => widget.onEdit(t, _originOf(row)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      () => Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Text(
          'Tap to edit · swipe left to delete',
          textAlign: TextAlign.center,
          style: TextStyle(color: p.muted, fontSize: 12),
        ),
      ),
    ];

    return ListView.builder(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
      itemCount: items.length,
      itemBuilder: (_, i) => items[i](),
    );
  }
}

/// Swipe left to delete. The red deepens and the bin grows as you drag,
/// with a tap of haptics once letting go would delete.
class _SwipeToDelete extends StatefulWidget {
  const _SwipeToDelete({required super.key, required this.enabled, required this.onDelete, required this.child});

  final bool enabled;
  final VoidCallback onDelete;
  final Widget child;

  @override
  State<_SwipeToDelete> createState() => _SwipeToDeleteState();
}

class _SwipeToDeleteState extends State<_SwipeToDelete> {
  final _progress = ValueNotifier<double>(0);

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final error = Theme.of(context).colorScheme.error;
    return Dismissible(
      key: widget.key!,
      direction: widget.enabled ? DismissDirection.endToStart : DismissDirection.none,
      onUpdate: (d) {
        _progress.value = d.progress;
        if (d.reached && !d.previousReached) HapticFeedback.mediumImpact();
      },
      onDismissed: (_) => widget.onDelete(),
      background: ValueListenableBuilder<double>(
        valueListenable: _progress,
        builder: (context, v, _) {
          // Full strength by the time the swipe would delete (40%).
          final t = (v / 0.4).clamp(0.0, 1.0);
          return Container(
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 12),
            color: error.withValues(alpha: 0.06 + 0.16 * t),
            child: Transform.scale(
              scale: 0.8 + 0.35 * t,
              child: Icon(AppIcons.delete, color: error, semanticLabel: 'Delete'),
            ),
          );
        },
      ),
      child: widget.child,
    );
  }
}

class _HeroFigure extends StatelessWidget {
  const _HeroFigure(this.label, this.value, this.icon);

  final String label;
  final double value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: NestColors.onHeroSoft),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(color: NestColors.onHeroSoft, fontSize: 12.5)),
          ],
        ),
        const SizedBox(height: 4),
        AnimatedAmount(
          value,
          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}

/// Removable chips for each active filter; nothing when none are on.
class _ActiveFilters extends StatelessWidget {
  const _ActiveFilters({required this.filter, required this.partnerName, required this.onChanged, this.walletNames = const {}});

  final TxnFilter filter;
  final Map<int, String> walletNames;
  final String partnerName;
  final ValueChanged<TxnFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    if (!filter.isActive) return const SizedBox.shrink();
    const kindLabels = {TxnKind.expense: 'Expenses', TxnKind.income: 'Income', TxnKind.savings: 'Savings'};
    final chips = <(String, TxnFilter)>[
      for (final k in filter.kinds) (kindLabels[k]!, filter.copyWith(kinds: {...filter.kinds}..remove(k))),
      for (final c in filter.categories) (categoryStyle(c).label, filter.copyWith(categories: {...filter.categories}..remove(c))),
      if (filter.payer != Payer.anyone)
        (filter.payer == Payer.me ? 'Paid by me' : 'Paid by $partnerName', filter.copyWith(payer: Payer.anyone)),
      if (filter.split != SplitFilter.any)
        (filter.split == SplitFilter.shared ? 'Shared' : 'Personal', filter.copyWith(split: SplitFilter.any)),
      for (final w in filter.wallets) (walletNames[w] ?? 'Wallet', filter.copyWith(wallets: {...filter.wallets}..remove(w))),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: SizedBox(
        height: 36,
        child: ListView(
          scrollDirection: Axis.horizontal,
          children: [
            for (final (label, without) in chips)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: InputChip(
                  label: Text(label),
                  onDeleted: () => onChanged(without),
                  deleteButtonTooltipMessage: 'Remove $label',
                  visualDensity: VisualDensity.compact,
                ),
              ),
            TextButton(onPressed: () => onChanged(TxnFilter.none), child: const Text('Clear all')),
          ],
        ),
      ),
    );
  }
}

/// Type, who paid, shared or personal, and categories, with a live count.
class _FilterSheet extends ConsumerStatefulWidget {
  const _FilterSheet({required this.initial, required this.base});

  final TxnFilter initial;

  /// The period's transactions, to count matches as filters change.
  final List<Txn> base;

  @override
  ConsumerState<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends ConsumerState<_FilterSheet> {
  late TxnFilter _f = widget.initial;

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    final me = ref.watch(meProvider);
    final partner = me.partner;
    final count = _f.apply(widget.base, me.user.id).length;
    final wallets = ref.watch(walletsProvider).value ?? const <Wallet>[];
    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(
        text,
        style: TextStyle(color: p.muted, fontWeight: FontWeight.w700, fontSize: 12.5),
      ),
    );

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 12, 0),
              child: Row(
                children: [
                  Expanded(child: Text('Filters', style: Theme.of(context).textTheme.titleLarge)),
                  TextButton(onPressed: () => setState(() => _f = TxnFilter.none), child: const Text('Reset')),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                children: [
                  label('TYPE'),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final (kind, text) in [(TxnKind.expense, 'Expenses'), (TxnKind.income, 'Income'), (TxnKind.savings, 'Savings')])
                        FilterChip(
                          label: Text(text),
                          selected: _f.kinds.contains(kind),
                          onSelected: (on) =>
                              setState(() => _f = _f.copyWith(kinds: on ? {..._f.kinds, kind} : ({..._f.kinds}..remove(kind)))),
                        ),
                    ],
                  ),
                  if (partner != null) ...[
                    label('PAID BY'),
                    PillTabs(
                      labels: ['Anyone', 'Me', partner.name],
                      index: _f.payer.index,
                      onChanged: (i) => setState(() => _f = _f.copyWith(payer: Payer.values[i])),
                    ),
                  ],
                  label('SHARED OR PERSONAL'),
                  PillTabs(
                    labels: const ['Any', 'Shared', 'Personal'],
                    index: _f.split.index,
                    onChanged: (i) => setState(() => _f = _f.copyWith(split: SplitFilter.values[i])),
                  ),
                  if (wallets.isNotEmpty) ...[
                    label('WALLET'),
                    Wrap(
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        for (final w in wallets)
                          FilterChip(
                            avatar: BrandBadge(brandOf(w.provider), size: 20),
                            // Both of you have a "Cash": say whose a partner's wallet is.
                            label: Text(w.isShared || w.ownerId == me.user.id ? w.name : '${w.name} · ${w.ownerName}'),
                            selected: _f.wallets.contains(w.id),
                            onSelected: (on) =>
                                setState(() => _f = _f.copyWith(wallets: on ? {..._f.wallets, w.id} : ({..._f.wallets}..remove(w.id)))),
                          ),
                      ],
                    ),
                  ],
                  label('CATEGORY'),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final c in expenseCategories)
                        FilterChip(
                          avatar: Icon(c.icon, size: 16, color: c.color),
                          label: Text(c.label),
                          selected: _f.categories.contains(c.key),
                          onSelected: (on) => setState(
                            () => _f = _f.copyWith(categories: on ? {..._f.categories, c.key} : ({..._f.categories}..remove(c.key))),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
              child: FilledButton(
                onPressed: () => Navigator.pop(context, _f),
                child: Text(count == 1 ? 'Show 1 result' : 'Show $count results'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
