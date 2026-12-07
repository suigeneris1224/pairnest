import 'package:flutter/material.dart';

/// Spacing steps on the 4/8-point grid, used between and inside cards.
abstract final class Space {
  static const xs = 4.0;
  static const sm = 8.0;
  static const md = 12.0;
  static const lg = 16.0;
  static const xl = 24.0;
  static const xxl = 32.0;

  /// Padding around a page's scrolling content.
  static const page = EdgeInsets.fromLTRB(16, 8, 16, 24);

  /// Inset of a bottom sheet's content.
  static const sheet = EdgeInsets.fromLTRB(24, 0, 24, 24);
}

/// The type scale: every Text in the app uses one of these sizes.
abstract final class TextSize {
  /// Secondary lines, labels, captions.
  static const caption = 12.0;

  /// Body text and list rows.
  static const body = 14.0;

  /// Card titles and row amounts.
  static const title = 16.0;

  /// Section and sheet headings, secondary figures.
  static const headline = 22.0;

  /// The headline figure of a page (balances, totals).
  static const display = 32.0;

  /// The one amount being typed in, on Add Expense and amount sheets.
  static const hero = 44.0;
}

/// Corner radii, from small fields up to hero cards and pills.
abstract final class Radii {
  static const field = 16.0;
  static const tile = 16.0;
  static const card = 24.0;
  static const hero = 28.0;
  static const pill = 40.0;
}

/// Soft shadows for cream cards and deep-green hero cards.
abstract final class Elevation {
  static List<BoxShadow> card({required bool dark}) => [
    BoxShadow(
      color: Colors.black.withValues(alpha: dark ? 0.25 : 0.05),
      blurRadius: 16,
      offset: const Offset(0, 6),
    ),
  ];

  static List<BoxShadow> hero(Color base) => [BoxShadow(color: base.withValues(alpha: 0.28), blurRadius: 24, offset: const Offset(0, 12))];

  /// A floating bar (the tab bar), tinted with the palette instead of black.
  static List<BoxShadow> floating(Color tint, {required bool dark}) => [
    BoxShadow(
      color: (dark ? Colors.black : tint).withValues(alpha: dark ? 0.4 : 0.14),
      blurRadius: 24,
      offset: const Offset(0, 8),
    ),
  ];
}

/// Colors that don't change with the palette.
abstract final class NestColors {
  /// Primary text and icons on deep hero cards.
  static const onHero = Colors.white;

  /// Secondary text on deep hero cards.
  static const onHeroSoft = Color(0xDDFFFFFF);

  /// Faint text on hero cards (card numbers, hints).
  static const onHeroFaint = Color(0xCCFFFFFF);

  /// A bar or figure that has gone past its budget.
  static const overBudget = Color(0xFFD9534F);

  /// Over-budget fill or warning text on a hero card's translucent track.
  static const overBudgetOnHero = Color(0xFFFFB4A8);

  /// The unread dot on the bell.
  static const badge = Color(0xFFEF8A7A);

  /// Ink for a white button sitting on a hero card.
  static const heroInk = Color(0xFF2E3D63);

  /// Money coming in, a goal reached.
  static const success = Color(0xFF3F8F5F);
}

/// Money in figures: tabular digits, so amounts don't jitter as they count.
const tabular = [FontFeature.tabularFigures()];
