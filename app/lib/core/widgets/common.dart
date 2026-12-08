import 'package:flutter/material.dart';

import '../../l10n/l10n.dart';

import 'package:go_router/go_router.dart';

import '../motion/motion.dart';
import '../theme/app_icons.dart';
import '../theme/palettes.dart';
import '../theme/tokens.dart';
import 'member_avatar.dart';

export 'kit.dart';

/// Rounded cream card with a soft shadow, the main surface in Pairnest.
class PairnestCard extends StatelessWidget {
  const PairnestCard({super.key, required this.child, this.padding = const EdgeInsets.all(16), this.onTap, this.color});

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    final radius = BorderRadius.circular(Radii.card);
    final card = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: radius,
        boxShadow: Elevation.card(dark: p.isDark),
      ),
      child: Material(
        color: color ?? p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(color: p.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      ),
    );
    return onTap == null ? card : PressScale(child: card);
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 0, 8),
      child: Row(
        children: [
          Expanded(child: Text(title, style: Theme.of(context).textTheme.titleMedium)),
          if (action != null)
            TextButton(
              onPressed: onAction,
              child: Text(action!, style: const TextStyle(fontWeight: FontWeight.w600)),
            ),
        ],
      ),
    );
  }
}

/// Rounded progress bar used for budgets and goals.
class SoftProgress extends StatelessWidget {
  const SoftProgress(this.value, {super.key, this.color, this.height = 8});

  final double value;
  final Color? color;
  final double height;

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    final v = value.clamp(0.0, 1.0);
    final barColor = value > 1 ? NestColors.overBudget : (color ?? p.primary);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height),
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: Stack(
          children: [
            Positioned.fill(child: ColoredBox(color: p.soft)),
            AnimatedProgressValue(
              value: v,
              builder: (context, w) => FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: w,
                child: Container(
                  decoration: BoxDecoration(color: barColor, borderRadius: BorderRadius.circular(height)),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Segmented pill tabs (Recent / Both / Trends, Expense / Income, ...).
/// A filled thumb slides to the picked tab.
class PillTabs extends StatelessWidget {
  const PillTabs({super.key, required this.labels, required this.index, required this.onChanged});

  final List<String> labels;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final p = context.pn;
    final n = labels.length;
    final duration = Motion.durationOf(context, Motion.medium);
    // Each segment is a full 48 tall to tap; the highlight is inset
    // inside it, so the control looks the same as a padded track.
    return Container(
      decoration: BoxDecoration(
        color: p.soft.withValues(alpha: p.isDark ? 1 : 0.6),
        borderRadius: BorderRadius.circular(Radii.pill),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              alignment: Alignment(n < 2 ? 0 : -1 + 2 * index / (n - 1), 0),
              duration: duration,
              curve: Motion.emphasized,
              child: FractionallySizedBox(
                widthFactor: 1 / n,
                heightFactor: 1,
                child: Padding(
                  padding: const EdgeInsets.all(Space.xs),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: p.primaryDeep,
                      borderRadius: BorderRadius.circular(Radii.pill),
                      boxShadow: [BoxShadow(color: p.primaryDeep.withValues(alpha: 0.25), blurRadius: 8, offset: const Offset(0, 2))],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Material(
            type: MaterialType.transparency,
            child: Row(
              children: [
                for (var i = 0; i < n; i++)
                  Expanded(
                    child: Semantics(
                      button: true,
                      selected: i == index,
                      child: InkWell(
                        onTap: () => onChanged(i),
                        customBorder: const StadiumBorder(),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(minHeight: 48),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: Space.sm),
                            child: Center(
                              child: AnimatedDefaultTextStyle(
                                duration: duration,
                                curve: Motion.curve,
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: TextSize.body,
                                  color: i == index ? p.onPrimary : p.muted,
                                ),
                                child: Text(labels[i], maxLines: 1, overflow: TextOverflow.ellipsis),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class PartnerAvatar extends StatelessWidget {
  const PartnerAvatar({super.key, required this.name, required this.color, this.size = 36});

  final String name;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: context.pn.surface, width: 2),
      ),
      alignment: Alignment.center,
      child: Text(
        name.isEmpty ? '?' : name.characters.first.toUpperCase(),
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: size * 0.42),
      ),
    );
  }
}

/// Two overlapping avatars, used for "both of us" markers.
class CoupleAvatars extends StatelessWidget {
  const CoupleAvatars({super.key, required this.names, required this.colors, this.size = 28, this.userIds});

  final List<String> names;

  /// When given, each shows that member's photo if they have one.
  final List<int>? userIds;
  final List<Color> colors;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size + (names.length - 1) * size * 0.6,
      height: size,
      child: Stack(
        children: [
          for (var i = 0; i < names.length; i++)
            Positioned(
              left: i * size * 0.6,
              child: userIds == null
                  ? PartnerAvatar(name: names[i], color: colors[i % colors.length], size: size)
                  : MemberAvatar(userId: userIds![i], name: names[i], size: size),
            ),
        ],
      ),
    );
  }
}

/// Title with a back arrow, like the mockup's sub-screens.
/// Tracks whether the page's main list has scrolled under its header, so
/// [PageHeader] can collapse its large title and show a bar, the way iOS
/// navigation bars and Material 3 top app bars do.
class ScrollEdgeScope extends StatefulWidget {
  const ScrollEdgeScope({super.key, required this.child});

  final Widget child;

  /// Whether content is scrolled under the header of the page around [context].
  static bool scrolledUnder(BuildContext context) => context.dependOnInheritedWidgetOfExactType<_ScrollEdge>()?.under ?? false;

  @override
  State<ScrollEdgeScope> createState() => _ScrollEdgeScopeState();
}

class _ScrollEdgeScopeState extends State<ScrollEdgeScope> {
  var _under = false;

  bool _onScroll(ScrollNotification n) {
    // Only the page's own vertical list, not carousels or nested lists.
    if (n.depth != 0 || n.metrics.axis != Axis.vertical) return false;
    final offset = n.metrics.pixels - n.metrics.minScrollExtent;
    // Hysteresis: collapsing shrinks the header and grows the list, which
    // must not bounce it straight back open.
    final under = _under ? offset > 4 : offset > 24;
    if (under != _under) setState(() => _under = under);
    return false;
  }

  @override
  Widget build(BuildContext context) => NotificationListener<ScrollNotification>(
    onNotification: _onScroll,
    child: _ScrollEdge(under: _under, child: widget.child),
  );
}

class _ScrollEdge extends InheritedWidget {
  const _ScrollEdge({required this.under, required super.child});

  final bool under;

  @override
  bool updateShouldNotify(_ScrollEdge old) => old.under != under;
}

/// A page's title row. Tab roots ([showBack] false) open with a large title
/// that shrinks once the list scrolls under it; every header then gets a
/// bar with a hairline, so the edge between header and content stays clear.
class PageHeader extends StatelessWidget {
  const PageHeader(this.title, {super.key, this.trailing, this.showBack = true, this.onBack});

  final String title;
  final Widget? trailing;
  final bool showBack;

  /// Overrides the default pop (or go home).
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final canPop = Navigator.of(context).canPop();
    // A full-screen modal (Add Expense) closes with ✕ rather than going back.
    final route = ModalRoute.of(context);
    final modal = route is PageRoute && route.fullscreenDialog;
    final p = context.pn;
    final text = Theme.of(context).textTheme;
    final under = ScrollEdgeScope.scrolledUnder(context);
    final large = !showBack && !under;
    final duration = Motion.reduced(context) ? Duration.zero : Motion.fast;
    return AnimatedContainer(
      duration: duration,
      curve: Motion.curve,
      padding: const EdgeInsets.fromLTRB(8, 8, 8, 4),
      decoration: BoxDecoration(
        color: under ? p.surface.withValues(alpha: 0.92) : p.surface.withValues(alpha: 0),
        border: Border(bottom: BorderSide(color: under ? p.border : p.border.withValues(alpha: 0), width: 0.5)),
      ),
      child: Row(
        children: [
          if (showBack)
            IconButton(
              tooltip: modal ? context.l10n.close : context.l10n.back,
              icon: Icon(modal ? AppIcons.close : AppIcons.back),
              // Opened via a deep link there's nothing to pop, so head home.
              onPressed: onBack ?? () => canPop ? Navigator.of(context).pop() : context.go('/home'),
            )
          else
            const SizedBox(width: 12),
          Expanded(
            child: AnimatedDefaultTextStyle(
              duration: duration,
              curve: Motion.curve,
              style: (large ? text.headlineMedium : text.titleLarge)!,
              child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// A bottom sheet's title with a close button, so there's always a clear
/// way out besides dragging it down.
class SheetTitle extends StatelessWidget {
  const SheetTitle(this.title, {super.key});

  final String title;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
      IconButton(
        tooltip: context.l10n.close,
        visualDensity: VisualDensity.compact,
        icon: const Icon(AppIcons.close),
        onPressed: () => Navigator.of(context).pop(),
      ),
    ],
  );
}

class ErrorRetry extends StatelessWidget {
  const ErrorRetry({super.key, required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(AppIcons.offline, size: 40, color: context.pn.muted),
            const SizedBox(height: 12),
            Text(friendlyError(error), textAlign: TextAlign.center),
            const SizedBox(height: 12),
            TextButton(onPressed: onRetry, child: Text(context.l10n.tryAgain)),
          ],
        ),
      ),
    );
  }
}

/// Asks a yes/no question in a bottom sheet, the two buttons side by side
/// within thumb reach; true when confirmed. [destructive] paints the confirm
/// button in the error colour.
Future<bool> confirmDialog(
  BuildContext context, {
  required String title,
  String? message,
  required String keepLabel,
  required String confirmLabel,
  bool destructive = false,
}) async {
  // The theme's buttons are full width; side by side they share the row.
  const size = Size(0, 52);
  final ok = await showModalBottomSheet<bool>(
    context: context,
    useRootNavigator: true,
    builder: (sheet) {
      final error = Theme.of(sheet).colorScheme.error;
      return SafeArea(
        child: Padding(
          padding: Space.sheet,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(title, style: Theme.of(sheet).textTheme.titleLarge),
              if (message != null) ...[const SizedBox(height: 8), Text(message, style: TextStyle(color: sheet.pn.muted, height: 1.4))],
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(minimumSize: size, padding: const EdgeInsets.symmetric(horizontal: 12)),
                      onPressed: () => Navigator.pop(sheet, false),
                      child: Text(keepLabel, textAlign: TextAlign.center, maxLines: 2),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: size,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        backgroundColor: destructive ? error : null,
                        foregroundColor: destructive ? Colors.white : null,
                      ),
                      onPressed: () => Navigator.pop(sheet, true),
                      child: Text(confirmLabel, textAlign: TextAlign.center, maxLines: 2),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    },
  );
  return ok ?? false;
}

/// What to tell the person about [error]: a server or validation message,
/// never a Dart type error or stack detail.
String friendlyError(Object error) {
  if (error is! Exception) return 'Something went wrong. Try again.';
  final text = error.toString();
  return text.startsWith('Exception: ') ? text.substring(11) : text;
}

void showSnack(BuildContext context, String message, {String? actionLabel, VoidCallback? onAction}) =>
    showSnackOn(ScaffoldMessenger.of(context), message, actionLabel: actionLabel, onAction: onAction);

/// Like [showSnack], for callers that captured the messenger before their
/// route popped (e.g. "Saved · Undo" after closing a sheet).
void showSnackOn(ScaffoldMessengerState messenger, String message, {String? actionLabel, VoidCallback? onAction}) {
  messenger
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        action: actionLabel != null && onAction != null ? SnackBarAction(label: actionLabel, onPressed: onAction) : null,
        // Snack bars with an action persist by default; Undo should time out.
        persist: false,
        duration: const Duration(seconds: 5),
      ),
    );
}
