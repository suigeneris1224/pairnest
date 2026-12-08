import 'package:flutter/widgets.dart';

/// The most a fixed-shape surface (a card face, a tile) lets its text grow.
/// Past this the surface grows instead of the text, so nothing is cut off.
const maxCardTextScale = 1.6;

extension TextScaleX on BuildContext {
  /// How much larger than normal the user's text is: 1.0 by default,
  /// 2.0 at the largest accessibility sizes.
  double get textGrowth => MediaQuery.textScalerOf(this).scale(100) / 100;

  /// [textGrowth], but no more than a card's text is allowed to grow.
  double get cardGrowth => textGrowth.clamp(1.0, maxCardTextScale);

  /// Whether text is large enough that side-by-side layouts should stack.
  bool get largeText => textGrowth >= 1.25;
}

/// Lets [child]'s text grow only up to [maxCardTextScale].
class CardTextScale extends StatelessWidget {
  const CardTextScale({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(maxScaleFactor: maxCardTextScale, child: child);
}
