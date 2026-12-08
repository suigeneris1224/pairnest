import '../../core/pref_keys.dart';

import '../../l10n/l10n.dart';
import '../../core/analytics.dart';
import '../../core/widgets/text_scale.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_icons.dart';
import '../../core/widgets/nest_ui.dart';
import '../../core/format.dart';
import '../../core/mascot/mascot_controller.dart';
import '../../core/motion/motion.dart';
import '../../core/theme/palettes.dart';
import '../../core/theme/tokens.dart';
import '../../core/widgets/bank_card.dart';
import '../../core/widgets/categories.dart';
import '../../core/widgets/common.dart';
import '../../core/widgets/member_avatar.dart';
import '../../core/widgets/wallet_brands.dart';
import '../../data/models.dart';
import '../../data/providers.dart';

const paymentMethods = {'cash': 'Cash', 'card': 'Card', 'gcash': 'GCash', 'maya': 'Maya', 'bank': 'Bank transfer'};

/// Opens a transaction for editing; [origin] is its row's place on screen,
/// so the editor can grow out of it.
class TxnEditArgs {
  const TxnEditArgs(this.txn, {this.origin});

  final Txn txn;
  final Rect? origin;
}

/// Adds a transaction, or edits [existing] when one is passed.
class AddTransactionScreen extends ConsumerStatefulWidget {
  const AddTransactionScreen({super.key, this.initialType = 'expense', this.existing});

  final String initialType;
  final Txn? existing;

  @override
  ConsumerState<AddTransactionScreen> createState() => _AddTransactionScreenState();
}

class _AddTransactionScreenState extends ConsumerState<AddTransactionScreen> {
  late final Txn? _existing = widget.existing;
  late final _amount = TextEditingController(text: _existing == null ? '' : AmountFormatter.format(_existing.amount));
  late final _title = TextEditingController(text: _existing?.title ?? '');
  late String _type = _existing?.type ?? (widget.initialType == 'income' ? 'income' : 'expense');
  late String _category = _existing != null && _existing.isExpense ? _existing.category : 'food';
  late String _payment = paymentMethods.containsKey(_existing?.paymentMethod) ? _existing!.paymentMethod : 'cash';
  late DateTime _date = _existing?.occurredOn ?? DateTime.now();
  late bool _split = _existing?.isSplit ?? true;
  late int _paidBy = _existing?.userId ?? ref.read(meProvider).user.id;
  late int? _walletId = _existing != null ? _existing.walletId : ref.read(prefsProvider).getInt(_lastWalletKey);

  /// "No wallet" on purpose. Edits keep exactly what they had; a new expense
  /// otherwise falls back to the payer's Cash.
  late bool _noWallet = _existing != null;
  bool _busy = false;

  /// Saved: the button shows a check for a beat before the screen closes.
  bool _done = false;

  /// Bumped to shake the amount field when it can't be saved.
  int _amountShake = 0;
  final _amountFocus = FocusNode();

  static const _lastWalletKey = PrefKeys.lastWallet;

  bool get _isExpense => _type == 'expense';
  bool get _editing => _existing != null;

  @override
  void dispose() {
    _amountFocus.dispose();
    _amount.dispose();
    _title.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await pickDate(context, initial: _date, first: DateTime(2020), last: DateTime.now().add(const Duration(days: 365)));
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _save() async {
    if (_busy) return;
    final amount = AmountFormatter.parse(_amount.text);
    if (amount == null || amount <= 0) {
      setState(() => _amountShake++);
      Haptics.warning();
      showSnack(context, context.l10n.enterAmount);
      return;
    }
    final category = _isExpense ? _category : 'income';
    final title = _title.text.trim().isEmpty ? categoryStyle(category).label : _title.text.trim();

    final draft = TxnDraft(
      type: _type,
      amount: amount,
      category: category,
      title: title,
      paymentMethod: _payment,
      isSplit: _isExpense && _split,
      occurredOn: _date,
      paidBy: _isExpense ? _paidBy : _existing?.userId,
      walletId: _usableWallet(ref.read(walletsProvider).value ?? const [])?.id,
    );
    if (draft.walletId != null) ref.read(prefsProvider).setInt(_lastWalletKey, draft.walletId!);
    final repo = ref.read(repositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    setState(() => _busy = true);
    try {
      if (_editing) {
        await repo.updateTransaction(_existing!.id, draft);
        invalidateMoney(ref);
        await _celebrate();
        if (mounted) Navigator.of(context).pop();
        showSnackOn(messenger, l10n.changesSaved);
      } else {
        final saved = await repo.addTransaction(draft);
        if (_isExpense) ref.read(funnelProvider).reached(AnalyticsEvent.firstExpense);
        invalidateMoney(ref);
        final mascot = ref.read(mascotControllerProvider);
        await _celebrate();
        if (mounted) Navigator.of(context).pop();
        // Once this screen has slid away, the Home birds glance down at the new entry.
        if (_isExpense) Future.delayed(const Duration(milliseconds: 400), () => mascot.react(MascotReaction.glance));
        showSnackOn(
          messenger,
          _isExpense ? l10n.expenseSaved : l10n.incomeSaved,
          actionLabel: l10n.undo,
          onAction: () => _undo(() => repo.deleteTransaction(saved.id), messenger),
        );
      }
    } catch (e) {
      if (mounted) showSnack(context, friendlyError(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The peak of logging something: the button turns into a check with a
  /// firm tap, held for a beat (skipped under reduced motion).
  Future<void> _celebrate() async {
    if (!mounted) return;
    Haptics.success();
    setState(() => _done = true);
    if (!Motion.reduced(context)) await Future<void>.delayed(const Duration(milliseconds: 360));
  }

  /// Whoever pays can use shared wallets and their own.
  int get _payer => _isExpense ? _paidBy : (_existing?.userId ?? ref.read(meProvider).user.id);

  /// Shared wallets, plus the payer's own when you are the payer: your
  /// partner's personal wallets are theirs to log.
  bool _canPick(Wallet w) => w.usableBy(_payer) && w.usableBy(ref.read(meProvider).user.id);

  Wallet? _usableWallet(List<Wallet> wallets) {
    final picked = wallets.where((w) => w.id == _walletId && _canPick(w)).firstOrNull;
    if (picked != null || _noWallet || !_isExpense) return picked;
    return wallets.where((w) => w.builtin && w.ownerId == _payer && _canPick(w)).firstOrNull;
  }

  /// Your Cash first, then shared wallets, then the rest.
  List<Wallet> _choices(List<Wallet> wallets) {
    int rank(Wallet w) => w.builtin ? 0 : (w.isShared ? 1 : 2);
    final usable = wallets.where(_canPick).toList();
    return [
      for (final r in [0, 1, 2])
        for (final w in usable)
          if (rank(w) == r) w,
    ];
  }

  Future<void> _delete() async {
    final txn = _existing!;
    final repo = ref.read(repositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final l10n = context.l10n;
    setState(() => _busy = true);
    try {
      await repo.deleteTransaction(txn.id);
      invalidateMoney(ref);
      if (mounted) Navigator.of(context).pop();
      showSnackOn(
        messenger,
        '"${txn.title}" deleted',
        actionLabel: l10n.undo,
        onAction: () => _undo(() => repo.addTransaction(TxnDraft.fromTxn(txn)), messenger),
      );
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        showSnack(context, friendlyError(e));
      }
    }
  }

  /// Runs an undo after this screen has closed, so it uses the captured
  /// container and messenger rather than this State.
  void _undo(Future<Object?> Function() action, ScaffoldMessengerState messenger) {
    final container = ProviderScope.containerOf(messenger.context, listen: false);
    action().then((_) => invalidateMoneyIn(container), onError: (Object e) => showSnackOn(messenger, friendlyError(e)));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    final me = ref.watch(meProvider);
    // Nothing new is logged for a partner who deleted their account.
    final partner = me.activePartner;
    final wallets = ref.watch(walletsProvider).value ?? const <Wallet>[];
    final selectedWallet = _usableWallet(wallets);
    return Scaffold(
      body: NestBackground(
        child: SafeArea(
          child: Column(
            children: [
              PageHeader(
                switch ((_editing, _isExpense)) {
                  (true, true) => context.l10n.editExpense,
                  (true, false) => context.l10n.editIncome,
                  (false, true) => context.l10n.addExpense,
                  (false, false) => context.l10n.addIncome,
                },
                trailing: _editing
                    ? TextButton(
                        onPressed: _busy ? null : _delete,
                        style: TextButton.styleFrom(foregroundColor: Theme.of(context).colorScheme.error),
                        child: Text(context.l10n.delete),
                      )
                    : null,
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  children: [
                    PillTabs(
                      labels: [context.l10n.expense, context.l10n.income],
                      index: _isExpense ? 0 : 1,
                      onChanged: (i) => setState(() => _type = i == 0 ? 'expense' : 'income'),
                    ),
                    const SizedBox(height: 16),
                    AmountInput(controller: _amount, focusNode: _amountFocus, autofocus: !_editing, shake: _amountShake),
                    _Reveal(
                      visible: _isExpense,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            FieldLabel(context.l10n.category),
                            GridView(
                              // Fewer, taller tiles when the text is large.
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: context.largeText ? 3 : 4,
                                mainAxisExtent: 72 + 24 * context.textGrowth,
                              ),
                              shrinkWrap: true,
                              padding: EdgeInsets.zero,
                              physics: const NeverScrollableScrollPhysics(),
                              children: [
                                for (final c in expenseCategories)
                                  CategoryChoice(style: c, selected: c.key == _category, onTap: () => setState(() => _category = c.key)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _title,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        labelText: context.l10n.title,
                        hintText: _isExpense ? context.l10n.whatWasItFor : context.l10n.salaryExample,
                        prefixIcon: Icon(AppIcons.edit, size: 20, color: p.muted),
                      ),
                    ),
                    const SizedBox(height: 24),
                    FieldLabel(context.l10n.when),
                    _DateChoice(date: _date, onChanged: (d) => setState(() => _date = d), onPick: _pickDate),
                    const SizedBox(height: 24),
                    FieldLabel(_isExpense ? context.l10n.paidWith : context.l10n.receivedIn),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: wallets.isEmpty
                          ? [
                              for (final e in paymentMethods.entries)
                                ChoiceChip(
                                  showCheckmark: false,
                                  label: Text(e.value),
                                  selected: _payment == e.key,
                                  onSelected: (_) => setState(() => _payment = e.key),
                                ),
                            ]
                          : [
                              for (final w in _choices(wallets))
                                ChoiceChip(
                                  showCheckmark: false,
                                  avatar: SelectPop(
                                    selected: selectedWallet?.id == w.id,
                                    scale: 1.15,
                                    child: BrandBadge(brandOf(w.provider), size: 22),
                                  ),
                                  label: Text(w.isShared ? '${w.name} · Ours' : w.name),
                                  selected: selectedWallet?.id == w.id,
                                  onSelected: (_) => setState(() {
                                    _walletId = w.id;
                                    _noWallet = false;
                                    // Paid from the shared pot: it's shared spending.
                                    if (w.isShared) _split = true;
                                  }),
                                ),
                              ChoiceChip(
                                showCheckmark: false,
                                label: Text(context.l10n.noWallet),
                                selected: selectedWallet == null,
                                onSelected: (_) => setState(() {
                                  _walletId = null;
                                  _noWallet = true;
                                }),
                              ),
                            ],
                    ),
                    // Who paid, and whether it's shared: one card for the two of you.
                    _Reveal(
                      visible: _isExpense,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 24),
                        child: PairnestCard(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Paid from a shared wallet: it came from the pot, not one person.
                              _Reveal(
                                visible: partner != null && !(selectedWallet?.isShared ?? false),
                                child: partner == null
                                    ? const SizedBox.shrink()
                                    : Column(
                                        crossAxisAlignment: CrossAxisAlignment.stretch,
                                        children: [
                                          Padding(
                                            padding: const EdgeInsets.fromLTRB(16, 8, 12, 8),
                                            child: Row(
                                              children: [
                                                Expanded(
                                                  child: Text(context.l10n.paidBy, style: const TextStyle(fontWeight: FontWeight.w600)),
                                                ),
                                                _Payer(
                                                  userId: me.user.id,
                                                  name: 'Me',
                                                  selected: _paidBy == me.user.id,
                                                  onTap: () => setState(() => _paidBy = me.user.id),
                                                ),
                                                const SizedBox(width: 8),
                                                _Payer(
                                                  userId: partner.id,
                                                  name: partner.name,
                                                  selected: _paidBy == partner.id,
                                                  onTap: () => setState(() => _paidBy = partner.id),
                                                ),
                                              ],
                                            ),
                                          ),
                                          Divider(height: 1, indent: 16, endIndent: 16, color: p.border),
                                        ],
                                      ),
                              ),
                              NestSwitchRow(
                                title: context.l10n.splitWithPartner,
                                subtitle: context.l10n.splitDetail,
                                value: _split,
                                onChanged: (v) => setState(() => _split = v),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                // Stays full-color while saving: a spinner replaces the label,
                // then a check pops in before the screen slides away.
                child: FilledButton(
                  onPressed: _save,
                  child: AnimatedSwap(
                    swapKey: _done ? 'done' : _busy,
                    duration: Motion.fast,
                    child: _done
                        ? SelectPop(
                            selected: true,
                            scale: 1.2,
                            child: Icon(AppIcons.check, color: p.onPrimary, semanticLabel: context.l10n.saved),
                          )
                        : _busy
                        ? Semantics(
                            label: context.l10n.saving,
                            child: SizedBox.square(dimension: 20, child: CircularProgressIndicator(strokeWidth: 2.4, color: p.onPrimary)),
                          )
                        : Text(context.l10n.save),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Today, yesterday, or another day from the calendar.
class _DateChoice extends StatelessWidget {
  const _DateChoice({required this.date, required this.onChanged, required this.onPick});

  final DateTime date;
  final ValueChanged<DateTime> onChanged;
  final VoidCallback onPick;

  @override
  Widget build(BuildContext context) {
    final today = DateUtils.dateOnly(DateTime.now());
    final yesterday = today.subtract(const Duration(days: 1));
    final index = DateUtils.isSameDay(date, today)
        ? 0
        : DateUtils.isSameDay(date, yesterday)
        ? 1
        : 2;
    return PillTabs(
      labels: [context.l10n.today, context.l10n.yesterday, index == 2 ? shortDate(date) : context.l10n.otherDay],
      index: index,
      onChanged: (i) => switch (i) {
        0 => onChanged(today),
        1 => onChanged(yesterday),
        _ => onPick(),
      },
    );
  }
}

/// One of the two of you, as a tappable avatar with a ring when picked.
class _Payer extends StatelessWidget {
  const _Payer({required this.userId, required this.name, required this.selected, required this.onTap});

  final int userId;
  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        borderRadius: BorderRadius.circular(Radii.tile),
        onTap: () {
          if (!selected) Haptics.selection();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Column(
            children: [
              SelectPop(
                selected: selected,
                child: AnimatedContainer(
                  duration: Motion.durationOf(context, Motion.fast),
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: selected ? p.primaryDeep : Colors.transparent, width: 2),
                  ),
                  child: Opacity(
                    opacity: selected ? 1 : 0.55,
                    child: MemberAvatar(userId: userId, name: name, size: 36),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                name,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: TextSize.caption,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  color: selected ? p.primaryDeep : p.muted,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Grows and fades a section in or out, so switching Expense and Income
/// (or a shared wallet hiding "Paid by") resizes the form smoothly.
class _Reveal extends StatelessWidget {
  const _Reveal({required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: Motion.durationOf(context, Motion.medium),
      curve: Motion.emphasized,
      alignment: Alignment.topCenter,
      child: AnimatedSwap(
        swapKey: visible,
        alignment: Alignment.topCenter,
        child: visible ? child : const SizedBox(width: double.infinity),
      ),
    );
  }
}
