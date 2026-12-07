import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import 'palettes.dart';
import 'tokens.dart';

ThemeData buildTheme(PairnestPalette p, {bool brandFonts = true}) {
  final brightness = p.isDark ? Brightness.dark : Brightness.light;
  final base = ThemeData(brightness: brightness, useMaterial3: true);

  var text = base.textTheme.apply(bodyColor: p.text, displayColor: p.text);
  if (brandFonts) {
    // Bundled in assets/fonts: Inter for text, Nunito for headings.
    text = text.apply(fontFamily: 'Inter');
    TextStyle? heading({TextStyle? textStyle, FontWeight? fontWeight}) => textStyle?.copyWith(fontFamily: 'Nunito', fontWeight: fontWeight);
    text = text.copyWith(
      displaySmall: heading(textStyle: text.displaySmall, fontWeight: FontWeight.w800),
      headlineMedium: heading(textStyle: text.headlineMedium, fontWeight: FontWeight.w800),
      headlineSmall: heading(textStyle: text.headlineSmall, fontWeight: FontWeight.w800),
      titleLarge: heading(textStyle: text.titleLarge, fontWeight: FontWeight.w800),
      titleMedium: heading(textStyle: text.titleMedium, fontWeight: FontWeight.w700),
    );
  }

  // The type scale (see [TextSize]), with tabular digits throughout so
  // amounts line up and don't jitter as they animate.
  TextStyle? sized(TextStyle? s, double size, [FontWeight? weight]) =>
      s?.copyWith(fontSize: size, fontWeight: weight ?? s.fontWeight, fontFeatures: tabular);
  text = text.copyWith(
    displaySmall: sized(text.displaySmall, TextSize.display),
    headlineMedium: sized(text.headlineMedium, TextSize.display),
    headlineSmall: sized(text.headlineSmall, TextSize.headline),
    titleLarge: sized(text.titleLarge, TextSize.headline),
    titleMedium: sized(text.titleMedium, TextSize.title),
    titleSmall: sized(text.titleSmall, TextSize.body, FontWeight.w600),
    bodyLarge: sized(text.bodyLarge, TextSize.title),
    bodyMedium: sized(text.bodyMedium, TextSize.body),
    bodySmall: sized(text.bodySmall, TextSize.caption),
    labelLarge: sized(text.labelLarge, TextSize.body, FontWeight.w600),
    labelMedium: sized(text.labelMedium, TextSize.caption, FontWeight.w600),
    labelSmall: sized(text.labelSmall, TextSize.caption, FontWeight.w600)?.copyWith(letterSpacing: 0.8, color: p.muted),
  );

  // Headings use the palette's deep tone, as in the dashboard design.
  text = text.copyWith(
    displaySmall: text.displaySmall?.copyWith(color: p.heading),
    headlineMedium: text.headlineMedium?.copyWith(color: p.heading),
    headlineSmall: text.headlineSmall?.copyWith(color: p.heading),
    titleLarge: text.titleLarge?.copyWith(color: p.heading),
    titleMedium: text.titleMedium?.copyWith(color: p.heading),
  );

  final fieldRadius = BorderRadius.circular(Radii.field);

  return base.copyWith(
    extensions: [p],
    scaffoldBackgroundColor: p.background,
    // Each platform's own page motion: iOS swipe-back, Android predictive back.
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {
        TargetPlatform.android: PredictiveBackPageTransitionsBuilder(),
        TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
        TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
      },
    ),
    textTheme: text,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: p.primaryDeep,
      onPrimary: p.onPrimary,
      primaryContainer: p.soft,
      onPrimaryContainer: p.text,
      secondary: p.accent,
      onSecondary: Colors.white,
      error: NestColors.overBudget,
      onError: Colors.white,
      surface: p.surface,
      onSurface: p.text,
      surfaceContainerHighest: p.soft,
      outline: p.border,
      outlineVariant: p.border,
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: p.background,
      foregroundColor: p.text,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: text.titleLarge,
    ),
    cardTheme: CardThemeData(
      color: p.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(Radii.card),
        side: BorderSide(color: p.border),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: p.primaryDeep,
        foregroundColor: p.onPrimary,
        minimumSize: const Size.fromHeight(52),
        shape: const StadiumBorder(),
        textStyle: text.titleMedium,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: p.primaryDeep,
        minimumSize: const Size.fromHeight(52),
        shape: const StadiumBorder(),
        side: BorderSide(color: p.primary),
        textStyle: text.titleMedium,
      ),
    ),
    textButtonTheme: TextButtonThemeData(style: TextButton.styleFrom(foregroundColor: p.primaryDeep)),
    chipTheme: ChipThemeData(
      backgroundColor: p.surface,
      selectedColor: p.soft,
      side: BorderSide(color: p.border),
      shape: const StadiumBorder(),
      labelStyle: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: p.surface,
      labelStyle: TextStyle(color: p.muted),
      hintStyle: TextStyle(color: p.muted.withValues(alpha: 0.7)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      border: OutlineInputBorder(
        borderRadius: fieldRadius,
        borderSide: BorderSide(color: p.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: fieldRadius,
        borderSide: BorderSide(color: p.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: fieldRadius,
        borderSide: BorderSide(color: p.primary, width: 1.5),
      ),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? Colors.white : null),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? p.primaryDeep : null),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: p.background,
      dragHandleColor: p.border,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    dialogTheme: DialogThemeData(backgroundColor: p.surface),
    snackBarTheme: SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: p.text,
      contentTextStyle: TextStyle(color: p.background),
      shape: RoundedRectangleBorder(borderRadius: fieldRadius),
    ),
    dividerTheme: DividerThemeData(color: p.border, space: 1),
    progressIndicatorTheme: ProgressIndicatorThemeData(color: p.primaryDeep),
  );
}
