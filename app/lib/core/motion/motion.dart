import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../format.dart';

/// Shared durations and curves so motion feels consistent across screens.
abstract final class Motion {
  static const fast = Duration(milliseconds: 180);
  static const medium = Duration(milliseconds: 320);
  static const slow = Duration(milliseconds: 600);
  static const curve = Curves.easeOutCubic;
  static const emphasized = Curves.easeInOutCubicEmphasized;

  /// A small overshoot for things that get picked (categories, chips, tabs).
  static const spring = Curves.easeOutBack;

  /// Gap between items in a staggered entrance.
  static const stagger = Duration(milliseconds: 50);

  static bool reduced(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// [d], or zero when the person asked for reduced motion.
  static Duration durationOf(BuildContext context, Duration d) => reduced(context) ? Duration.zero : d;
}

/// Fades and rises a child into place once, staggered by [index].
class FadeSlideIn extends StatefulWidget {
  const FadeSlideIn({super.key, required this.child, this.index = 0, this.offset = 12, this.animate = true});

  final Widget child;
  final int index;
  final double offset;

  /// False shows the child in place, e.g. for list rows scrolled in later.
  final bool animate;

  @override
  State<FadeSlideIn> createState() => _FadeSlideInState();
}

class _FadeSlideInState extends State<FadeSlideIn> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: Motion.slow);
  late final Animation<double> _curve = CurvedAnimation(parent: _controller, curve: Motion.curve);
  Timer? _delay;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_controller.isAnimating || _controller.isCompleted || _delay != null) return;
    if (!widget.animate || Motion.reduced(context)) {
      _controller.value = 1;
      return;
    }
    _delay = Timer(Motion.stagger * math.min(widget.index, 8), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _delay?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _curve,
      child: widget.child,
      builder: (context, child) => Opacity(
        opacity: _curve.value,
        child: Transform.translate(offset: Offset(0, widget.offset * (1 - _curve.value)), child: child),
      ),
    );
  }
}

/// A peso amount that counts smoothly from its previous value to the new one.
class AnimatedAmount extends StatefulWidget {
  const AnimatedAmount(this.value, {super.key, this.style, this.prefix = '', this.suffix = '', this.overflow});

  final double value;
  final TextStyle? style;
  final String prefix;
  final String suffix;
  final TextOverflow? overflow;

  @override
  State<AnimatedAmount> createState() => _AnimatedAmountState();
}

class _AnimatedAmountState extends State<AnimatedAmount> {
  late double _from = Motion.reduced(context) ? widget.value : 0;

  @override
  void didUpdateWidget(AnimatedAmount old) {
    super.didUpdateWidget(old);
    if (old.value != widget.value) _from = old.value;
  }

  @override
  Widget build(BuildContext context) {
    // Read the final figure once, not every frame of the count-up.
    final sign = widget.prefix == '-' ? 'minus ' : widget.prefix;
    return Semantics(
      label: '$sign${spokenPeso(widget.value)}${widget.suffix}',
      excludeSemantics: true,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: _from, end: widget.value),
        duration: Motion.reduced(context) ? Duration.zero : Motion.slow * 1.5,
        curve: Motion.curve,
        builder: (context, v, _) => Text(
          '${widget.prefix}${peso(v.round())}${widget.suffix}',
          style: widget.style,
          overflow: widget.overflow,
          maxLines: widget.overflow == null ? null : 1,
        ),
      ),
    );
  }
}

/// Gives tappable surfaces a soft "press" squish.
class PressScale extends StatefulWidget {
  const PressScale({super.key, required this.child, this.enabled = true});

  final Widget child;
  final bool enabled;

  @override
  State<PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<PressScale> {
  bool _down = false;

  void _set(bool down) {
    if (widget.enabled && _down != down) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _set(true),
      onPointerUp: (_) => _set(false),
      onPointerCancel: (_) => _set(false),
      child: AnimatedScale(
        scale: _down && !Motion.reduced(context) ? 0.97 : 1,
        duration: Motion.fast,
        curve: Motion.curve,
        child: widget.child,
      ),
    );
  }
}

/// Crossfades between children with a slight slide. A new [swapKey]
/// starts a swap; [direction] -1 or 1 slides sideways (e.g. months),
/// 0 rises gently.
class AnimatedSwap extends StatelessWidget {
  const AnimatedSwap({
    super.key,
    required this.swapKey,
    required this.child,
    this.direction = 0,
    this.duration = Motion.medium,
    this.alignment = Alignment.center,
  });

  final Object? swapKey;
  final Widget child;
  final int direction;
  final Duration duration;
  final AlignmentGeometry alignment;

  @override
  Widget build(BuildContext context) {
    final key = ValueKey(swapKey);
    return AnimatedSwitcher(
      duration: Motion.durationOf(context, duration),
      switchInCurve: Motion.curve,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (current, previous) => Stack(alignment: alignment, children: [...previous, ?current]),
      transitionBuilder: (child, animation) {
        final incoming = child.key == key;
        final begin = direction == 0 ? Offset(0, incoming ? 0.15 : -0.15) : Offset(0.25 * direction * (incoming ? 1 : -1), 0);
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween(begin: begin, end: Offset.zero).animate(animation),
            child: child,
          ),
        );
      },
      child: KeyedSubtree(key: key, child: child),
    );
  }
}

/// Grows a picked item slightly, with a small overshoot.
class SelectPop extends StatelessWidget {
  const SelectPop({super.key, required this.selected, required this.child, this.scale = 1.08});

  final bool selected;
  final Widget child;
  final double scale;

  @override
  Widget build(BuildContext context) =>
      AnimatedScale(scale: selected ? scale : 1, duration: Motion.durationOf(context, Motion.medium), curve: Motion.spring, child: child);
}

/// Shakes its child sideways once each time [trigger] changes, e.g. on
/// invalid input.
class Shake extends StatefulWidget {
  const Shake({super.key, required this.trigger, required this.child});

  final int trigger;
  final Widget child;

  @override
  State<Shake> createState() => _ShakeState();
}

class _ShakeState extends State<Shake> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(vsync: this, duration: const Duration(milliseconds: 420));

  @override
  void didUpdateWidget(Shake old) {
    super.didUpdateWidget(old);
    if (old.trigger != widget.trigger && !Motion.reduced(context)) _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    child: widget.child,
    builder: (context, child) {
      final t = _controller.value;
      final dx = t == 0 || t == 1 ? 0.0 : math.sin(t * math.pi * 6) * 8 * (1 - t);
      return Transform.translate(offset: Offset(dx, 0), child: child);
    },
  );
}

/// Fills from 0 on first show, then glides between values: the motion
/// behind every progress bar.
class AnimatedProgressValue extends StatelessWidget {
  const AnimatedProgressValue({super.key, required this.value, required this.builder});

  /// Clamped to 0..1.
  final double value;
  final Widget Function(BuildContext context, double value) builder;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: value.clamp(0.0, 1.0)),
    duration: Motion.durationOf(context, Motion.slow * 1.5),
    curve: Motion.curve,
    builder: (context, v, _) => builder(context, v),
  );
}

/// The app's haptic vocabulary, so every screen taps back the same way on
/// iOS and Android. Never used for scrolling.
abstract final class Haptics {
  /// Moving between choices: tabs, chips, wheels, toggles.
  static Future<void> selection() => HapticFeedback.selectionClick();

  /// A small confirmation: undo, a light press.
  static Future<void> light() => HapticFeedback.lightImpact();

  /// Something worked: saved, goal reached.
  static Future<void> success() => HapticFeedback.mediumImpact();

  /// Something can't be done: an amount that won't save.
  static Future<void> warning() => HapticFeedback.heavyImpact();
}
