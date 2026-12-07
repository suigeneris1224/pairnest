import 'package:flutter/material.dart';

/// Spacing steps used between and inside cards.
abstract final class Space {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 20.0;
  static const xxl = 24.0;
}

/// Corner radii, from small fields up to hero cards and pills.
abstract final class Radii {
  static const field = 14.0;
  static const tile = 16.0;
  static const card = 24.0;
  static const hero = 26.0;
  static const pill = 40.0;
}

/// Soft shadows for cream cards and deep-green hero cards.
abstract final class Elevation {
  static List<BoxShadow> card({required bool dark}) => [
    BoxShadow(color: Colors.black.withValues(alpha: dark ? 0.25 : 0.05), blurRadius: 18, offset: const Offset(0, 6)),
  ];

  static List<BoxShadow> hero(Color base) => [
    BoxShadow(color: base.withValues(alpha: 0.28), blurRadius: 22, offset: const Offset(0, 10)),
  ];
}

/// Colors that don't change with the palette.
abstract final class NestColors {
  /// Secondary text on deep-green hero cards.
  static const onHeroSoft = Color(0xDDFFFFFF);

  /// A bar or figure that has gone past its budget.
  static const overBudget = Color(0xFFD9534F);

  /// Over-budget fill on a hero card's translucent track.
  static const overBudgetOnHero = Color(0xFFFFB4A8);
}
