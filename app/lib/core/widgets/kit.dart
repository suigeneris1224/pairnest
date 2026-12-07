import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../format.dart';
import '../motion/motion.dart';
import '../platform.dart';
import '../theme/app_icons.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';
import 'common.dart';
import 'nest_ui.dart';

// Shared building blocks for sheets, rows and inputs, so every screen
// picks, confirms and enters amounts the same way.

// ─── Action sheets ────────────────────────────────────────────────────────

/// One choice in [showActionSheet].
class SheetAction<T> {
  const SheetAction(
    this.value, {
    required this.icon,
    required this.label,
    this.subtitle,
    this.tone = Pastel.sage,
    this.destructive = false,
  });

  final T value;
  final IconData icon;
  final String label;
  final String? subtitle;
  final Pastel tone;
  final bool destructive;
}

/// A bottom sheet of choices with pastel icons; resolves to the picked
/// [SheetAction.value], or null when dismissed. [grid] lays them out as
/// icon-over-label tiles, four to a row, for menus of places to go.
Future<T?> showActionSheet<T>(
  BuildContext context, {
  required String title,
  required List<SheetAction<T>> actions,
  String? footer,
  bool grid = false,
}) {
  return showModalBottomSheet<T>(
    context: context,
    useRootNavigator: true,
    isScrollControlled: true,
    builder: (sheet) {
      final p = sheet.pn;
      return SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 12 on the right: the close button's own padding makes up the rest of 24.
            Padding(padding: const EdgeInsets.fromLTRB(24, 0, 12, 8), child: SheetTitle(title)),
            Flexible(
              child: SingleChildScrollView(
                child: grid
                    ? Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: LayoutBuilder(
                          builder: (context, box) {
                            final width = box.maxWidth / 4;
                            return Wrap(
                              runSpacing: 8,
                              children: [
                                for (final a in actions)
                                  SizedBox(
                                    width: width,
                                    child: _GridAction(action: a, onTap: () => Navigator.pop(sheet, a.value)),
                                  ),
                              ],
                            );
                          },
                        ),
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [for (final a in actions) _ActionRow(action: a, onTap: () => Navigator.pop(sheet, a.value))],
                      ),
              ),
            ),
            if (footer != null)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 0),
                child: Text(
                  footer,
                  style: TextStyle(color: p.muted, fontSize: TextSize.caption),
                ),
              ),
            const SizedBox(height: 16),
          ],
        ),
      );
    },
  );
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({required this.action, required this.onTap});

  final SheetAction<Object?> action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    final error = Theme.of(context).colorScheme.error;
    return Semantics(
      button: true,
      child: InkWell(
        onTap: () {
          Haptics.selection();
          onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: Row(
            children: [
              PastelIcon(action.icon, tone: action.destructive ? Pastel.peach : action.tone, size: 40),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      action.label,
                      style: TextStyle(fontWeight: FontWeight.w600, color: action.destructive ? error : p.text),
                    ),
                    if (action.subtitle != null)
                      Text(
                        action.subtitle!,
                        style: TextStyle(color: p.muted, fontSize: TextSize.caption),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GridAction extends StatelessWidget {
  const _GridAction({required this.action, required this.onTap});

  final SheetAction<Object?> action;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: PressScale(
        child: InkWell(
          borderRadius: BorderRadius.circular(Radii.tile),
          onTap: () {
            Haptics.selection();
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            child: Column(
              children: [
                PastelIcon(action.icon, tone: action.tone, size: 52),
                const SizedBox(height: 8),
                Text(
                  action.label,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  style: const TextStyle(fontSize: TextSize.caption, fontWeight: FontWeight.w600, height: 1.2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ─── Sheets ───────────────────────────────────────────────────────────────

/// A bottom sheet's frame: title with close button, a scrolling body, and
/// an optional [action] pinned below it within thumb reach. Open it with
/// `isScrollControlled: true` so the body can make room for the keyboard.
class SheetScaffold extends StatelessWidget {
  const SheetScaffold({super.key, required this.title, required this.children, this.action});

  final String title;
  final List<Widget> children;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(padding: const EdgeInsets.fromLTRB(24, 0, 12, 0), child: SheetTitle(title)),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
              ),
            ),
            if (action != null) Padding(padding: const EdgeInsets.fromLTRB(24, 0, 24, 16), child: action),
          ],
        ),
      ),
    );
  }
}

/// A small uppercase label above a group of fields or rows.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.padding = const EdgeInsets.only(bottom: 8)});

  final String text;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => Padding(
    padding: padding,
    child: Text(text.toUpperCase(), style: Theme.of(context).textTheme.labelSmall),
  );
}

// ─── Rows ─────────────────────────────────────────────────────────────────

/// A settings-style row: pastel icon, title and subtitle, and a chevron
/// (when tappable) or any [trailing] widget such as a switch.
class NestRow extends StatelessWidget {
  const NestRow({
    super.key,
    required this.title,
    this.icon,
    this.leading,
    this.tone = Pastel.sage,
    this.subtitle,
    this.trailing,
    this.onTap,
    this.destructive = false,
    this.enabled = true,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  });

  final String title;
  final IconData? icon;

  /// Shown instead of [icon]'s pastel badge, e.g. an avatar.
  final Widget? leading;

  /// Dimmed and untappable when false.
  final bool enabled;
  final Pastel tone;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback? onTap;
  final bool destructive;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    final error = Theme.of(context).colorScheme.error;
    final tap = enabled ? onTap : null;
    final end = trailing ?? (tap == null ? null : Icon(AppIcons.chevronRight, color: p.muted, size: 20));
    final row = MergeSemantics(
      child: Semantics(
        button: tap != null,
        enabled: enabled,
        child: InkWell(
          onTap: tap,
          borderRadius: BorderRadius.circular(Radii.tile),
          child: Padding(
            padding: padding,
            child: Row(
              children: [
                if (leading != null || icon != null) ...[
                  leading ?? PastelIcon(icon!, tone: destructive ? Pastel.peach : tone, size: 40),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(fontWeight: FontWeight.w600, color: destructive ? error : p.text),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          subtitle!,
                          style: TextStyle(color: p.muted, fontSize: TextSize.caption, height: 1.3),
                        ),
                      ],
                    ],
                  ),
                ),
                if (end != null) ...[const SizedBox(width: 8), end],
              ],
            ),
          ),
        ),
      ),
    );
    return enabled ? row : Opacity(opacity: 0.5, child: row);
  }
}

/// A [NestRow] with a switch; tapping anywhere on the row flips it.
class NestSwitchRow extends StatelessWidget {
  const NestSwitchRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.icon,
    this.tone = Pastel.sage,
    this.subtitle,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
  });

  final String title;
  final bool value;
  final ValueChanged<bool> onChanged;
  final IconData? icon;
  final Pastel tone;
  final String? subtitle;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) => NestRow(
    title: title,
    subtitle: subtitle,
    icon: icon,
    tone: tone,
    padding: padding,
    onTap: () {
      Haptics.selection();
      onChanged(!value);
    },
    trailing: Switch.adaptive(value: value, onChanged: onChanged),
  );
}

// ─── Amounts ──────────────────────────────────────────────────────────────

/// Keeps an amount to digits and one decimal point (two places at most),
/// grouping thousands as you type: 12500 → 12,500.
class AmountFormatter extends TextInputFormatter {
  const AmountFormatter();

  static final _notAmount = RegExp(r'[^0-9.]');
  static final _leadingZeros = RegExp(r'^0+(?=\d)');
  static final _thousands = RegExp(r'\B(?=(\d{3})+(?!\d))');

  /// [value] written the way the formatter would show it.
  static String format(double value) {
    final plain = value == value.roundToDouble() ? value.toStringAsFixed(0) : value.toStringAsFixed(2);
    return const AmountFormatter().formatEditUpdate(TextEditingValue.empty, TextEditingValue(text: plain)).text;
  }

  /// The number in a field this formatter fills, or null when blank.
  static double? parse(String text) => double.tryParse(text.replaceAll(',', ''));

  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final raw = newValue.text.replaceAll(_notAmount, '');
    final dot = raw.indexOf('.');
    final whole = (dot < 0 ? raw : raw.substring(0, dot)).replaceFirst(_leadingZeros, '');
    var cents = dot < 0 ? null : raw.substring(dot + 1).replaceAll('.', '');
    if (cents != null && cents.length > 2) cents = cents.substring(0, 2);
    // Nine digits is ₱999,999,999: plenty, and keeps the figure on one line.
    if (whole.length > 9) return oldValue;
    final grouped = whole.replaceAll(_thousands, ',');
    final text = cents == null ? grouped : '${grouped.isEmpty ? '0' : grouped}.$cents';
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

/// The amount being entered, as the page's headline: a large centred ₱
/// figure on a soft panel that deepens while focused (no outline). [shake] bumps to shake
/// it when the amount can't be saved.
class AmountInput extends StatefulWidget {
  const AmountInput({
    super.key,
    required this.controller,
    this.focusNode,
    this.autofocus = false,
    this.shake = 0,
    this.label,
    this.size = TextSize.hero,
    this.onSubmitted,
  });

  final TextEditingController controller;
  final FocusNode? focusNode;
  final bool autofocus;
  final int shake;
  final String? label;
  final double size;
  final ValueChanged<String>? onSubmitted;

  @override
  State<AmountInput> createState() => _AmountInputState();
}

class _AmountInputState extends State<AmountInput> {
  FocusNode? _own;
  FocusNode get _focus => widget.focusNode ?? (_own ??= FocusNode());

  @override
  void dispose() {
    _own?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    final big = Theme.of(context).textTheme.headlineMedium!.copyWith(fontSize: widget.size, height: 1.15);
    return Shake(
      trigger: widget.shake,
      child: ListenableBuilder(
        listenable: _focus,
        builder: (context, _) {
          final focused = _focus.hasFocus;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _focus.requestFocus,
            child: AnimatedContainer(
              duration: Motion.durationOf(context, Motion.fast),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
              decoration: BoxDecoration(
                color: p.soft.withValues(alpha: focused ? 0.8 : 0.45),
                borderRadius: BorderRadius.circular(Radii.card),
              ),
              child: Column(
                children: [
                  if (widget.label != null) FieldLabel(widget.label!),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      AnimatedDefaultTextStyle(
                        duration: Motion.durationOf(context, Motion.fast),
                        style: big.copyWith(color: focused ? p.primaryDeep : p.muted, fontSize: widget.size * 0.7),
                        child: const Text('₱'),
                      ),
                      const SizedBox(width: 4),
                      Flexible(
                        child: IntrinsicWidth(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(minWidth: 24),
                            child: TextField(
                              controller: widget.controller,
                              focusNode: _focus,
                              autofocus: widget.autofocus,
                              keyboardType: const TextInputType.numberWithOptions(decimal: true),
                              textInputAction: TextInputAction.done,
                              inputFormatters: const [AmountFormatter()],
                              onSubmitted: widget.onSubmitted,
                              style: big.copyWith(color: p.heading),
                              cursorColor: p.primaryDeep,
                              // Every border spelled out: left null, the theme's
                              // green focusedBorder fills in.
                              decoration: InputDecoration(
                                isCollapsed: true,
                                hintText: '0',
                                hintStyle: big.copyWith(color: p.muted.withValues(alpha: 0.5)),
                                filled: false,
                                border: InputBorder.none,
                                enabledBorder: InputBorder.none,
                                focusedBorder: InputBorder.none,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ─── Month switcher ───────────────────────────────────────────────────────

/// ‹ Month Year › in a soft pill; the label slides the way you moved.
class MonthSwitcher extends StatefulWidget {
  const MonthSwitcher({super.key, required this.month, required this.onShift, this.canGoNext = true, this.trailing = const []});

  final DateTime month;
  final ValueChanged<int> onShift;
  final bool canGoNext;

  /// Extra round buttons after the pill (date range, recap, ...).
  final List<Widget> trailing;

  @override
  State<MonthSwitcher> createState() => _MonthSwitcherState();
}

class _MonthSwitcherState extends State<MonthSwitcher> {
  int _direction = 0;

  @override
  void didUpdateWidget(MonthSwitcher old) {
    super.didUpdateWidget(old);
    if (old.month != widget.month) _direction = widget.month.isAfter(old.month) ? 1 : -1;
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Flexible(
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(Radii.pill),
              border: Border.all(color: p.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Previous month',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(AppIcons.chevronLeft, size: 20),
                  onPressed: () => widget.onShift(-1),
                ),
                Flexible(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 128),
                    child: ClipRect(
                      child: AnimatedSwap(
                        swapKey: widget.month,
                        direction: _direction,
                        child: Text(
                          monthLabel(widget.month),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Next month',
                  visualDensity: VisualDensity.compact,
                  icon: const Icon(AppIcons.chevronRight, size: 20),
                  onPressed: widget.canGoNext ? () => widget.onShift(1) : null,
                ),
              ],
            ),
          ),
        ),
        for (final t in widget.trailing) ...[const SizedBox(width: 8), t],
      ],
    );
  }
}

/// A round outlined icon button that sits beside a [MonthSwitcher].
class RoundIconButton extends StatelessWidget {
  const RoundIconButton({super.key, required this.icon, required this.tooltip, required this.onPressed, this.badge = false});

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool badge;

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: p.surface,
        side: BorderSide(color: p.border),
        fixedSize: const Size.square(48),
      ),
      icon: Badge(isLabelVisible: badge, smallSize: 8, backgroundColor: NestColors.badge, child: Icon(icon, size: 20)),
    );
  }
}

// ─── Date and time ────────────────────────────────────────────────────────

/// Picks a day: the iOS wheel in a sheet on iPhone, the Material calendar on
/// Android. Null when dismissed.
Future<DateTime?> pickDate(BuildContext context, {required DateTime initial, required DateTime first, required DateTime last}) {
  if (!isCupertino(context)) {
    return showDatePicker(context: context, initialDate: _clamp(initial, first, last), firstDate: first, lastDate: last);
  }
  return _wheel(context, mode: CupertinoDatePickerMode.date, initial: initial, first: first, last: last);
}

/// Picks a day and a time: one wheel on iPhone; the calendar then the clock
/// on Android (a skipped clock keeps [initial]'s time).
Future<DateTime?> pickDateTime(BuildContext context, {required DateTime initial, required DateTime first, required DateTime last}) async {
  if (isCupertino(context)) {
    return _wheel(context, mode: CupertinoDatePickerMode.dateAndTime, initial: initial, first: first, last: last);
  }
  final day = await showDatePicker(context: context, initialDate: _clamp(initial, first, last), firstDate: first, lastDate: last);
  if (day == null || !context.mounted) return null;
  final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(initial));
  final t = time ?? TimeOfDay.fromDateTime(initial);
  return DateTime(day.year, day.month, day.day, t.hour, t.minute);
}

DateTime _clamp(DateTime d, DateTime first, DateTime last) => d.isBefore(first) ? first : (d.isAfter(last) ? last : d);

Future<DateTime?> _wheel(
  BuildContext context, {
  required CupertinoDatePickerMode mode,
  required DateTime initial,
  required DateTime first,
  required DateTime last,
}) {
  final p = context.pn;
  var value = _clamp(initial, first, last);
  return showModalBottomSheet<DateTime>(
    context: context,
    useRootNavigator: true,
    showDragHandle: false,
    builder: (sheet) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
            child: Row(
              children: [
                TextButton(onPressed: () => Navigator.pop(sheet), child: const Text('Cancel')),
                const Spacer(),
                TextButton(
                  onPressed: () => Navigator.pop(sheet, value),
                  child: const Text('Done', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ),
          SizedBox(
            height: 216,
            child: CupertinoTheme(
              data: CupertinoThemeData(
                brightness: p.isDark ? Brightness.dark : Brightness.light,
                primaryColor: p.primaryDeep,
                textTheme: CupertinoTextThemeData(dateTimePickerTextStyle: TextStyle(color: p.text, fontSize: 21)),
              ),
              child: CupertinoDatePicker(
                mode: mode,
                initialDateTime: value,
                minimumDate: first,
                maximumDate: last,
                minuteInterval: 1,
                onDateTimeChanged: (v) {
                  Haptics.selection();
                  value = v;
                },
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    ),
  );
}

// ─── Codes ────────────────────────────────────────────────────────────────

/// A short code typed into separate boxes, like a one-time passcode:
/// letters and digits only, upper-cased, with a Paste button. Calls
/// [onCompleted] once every box is filled.
class CodeInput extends StatefulWidget {
  const CodeInput({
    super.key,
    required this.controller,
    this.length = 6,
    this.onCompleted,
    this.label = 'Invite code',
    this.autofocus = false,
  });

  final TextEditingController controller;
  final int length;
  final ValueChanged<String>? onCompleted;
  final String label;
  final bool autofocus;

  @override
  State<CodeInput> createState() => _CodeInputState();
}

class _CodeInputState extends State<CodeInput> {
  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  void _changed(String v) {
    if (v.length == widget.length) {
      Haptics.light();
      widget.onCompleted?.call(v);
    }
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final code = (data?.text ?? '').toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (code.isEmpty) return;
    final v = code.substring(0, code.length.clamp(0, widget.length));
    widget.controller.value = TextEditingValue(
      text: v,
      selection: TextSelection.collapsed(offset: v.length),
    );
    _changed(v);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    final style = Theme.of(context).textTheme.headlineSmall?.copyWith(color: p.heading, fontWeight: FontWeight.w800);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Stack(
          children: [
            ListenableBuilder(
              listenable: Listenable.merge([widget.controller, _focus]),
              builder: (context, _) {
                final text = widget.controller.text;
                return Row(
                  children: [
                    for (var i = 0; i < widget.length; i++) ...[
                      if (i > 0) const SizedBox(width: Space.sm),
                      Expanded(
                        child: AnimatedContainer(
                          duration: Motion.durationOf(context, Motion.fast),
                          height: 56,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: p.surface,
                            borderRadius: BorderRadius.circular(Radii.field - 4),
                            border: Border.all(
                              color: _focus.hasFocus && i == text.length.clamp(0, widget.length - 1) ? p.primary : p.border,
                              width: _focus.hasFocus && i == text.length.clamp(0, widget.length - 1) ? 2 : 1,
                            ),
                          ),
                          child: Text(i < text.length ? text[i] : '', style: style),
                        ),
                      ),
                    ],
                  ],
                );
              },
            ),
            // The real field: invisible, over the boxes, so taps, typing and
            // the keyboard all work as usual.
            Positioned.fill(
              child: Opacity(
                opacity: 0,
                child: TextField(
                  controller: widget.controller,
                  focusNode: _focus,
                  autofocus: widget.autofocus,
                  maxLength: widget.length,
                  autocorrect: false,
                  enableSuggestions: false,
                  textCapitalization: TextCapitalization.characters,
                  showCursor: false,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[A-Za-z0-9]')),
                    TextInputFormatter.withFunction((_, v) => v.copyWith(text: v.text.toUpperCase())),
                  ],
                  onChanged: _changed,
                  decoration: InputDecoration(
                    labelText: widget.label,
                    counterText: '',
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                ),
              ),
            ),
          ],
        ),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(onPressed: _paste, icon: const Icon(AppIcons.copy, size: 16), label: const Text('Paste')),
        ),
      ],
    );
  }
}
