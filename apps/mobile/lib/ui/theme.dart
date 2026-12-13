import 'package:flutter/material.dart';

/// Night sky and gold, taken from the artwork in `assets/`. The same palette as the web app.
abstract final class Brand {
  static const navy = Color(0xFF030A1A);
  static const panel = Color(0xFF0C1429);
  static const raised = Color(0xFF15203A);
  static const line = Color(0xFF3D3424);
  static const gold = Color(0xFFF7C873);
  static const goldLight = Color(0xFFFFE2A3);
  static const goldDeep = Color(0xFFE8993A);
  static const ink = Color(0xFFF2EEE3);
  static const muted = Color(0xFFB7BACB);

  /// Serif headings, as in the artwork.
  static const serif = TextStyle(
    fontFamily: 'serif',
    fontFamilyFallback: ['Georgia', 'Noto Serif Devanagari'],
    color: goldLight,
    fontWeight: FontWeight.w600,
  );
}

/// Spaced capitals suit Latin text; spacing would pull Devanagari vowel signs apart.
double tracking(String languageCode, double spacing) =>
    languageCode == 'hi' ? 0 : spacing;

ThemeData appTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.dark,
    primary: Brand.gold,
    onPrimary: Color(0xFF231703),
    secondary: Brand.goldDeep,
    onSecondary: Color(0xFF231703),
    secondaryContainer: Brand.raised,
    onSecondaryContainer: Brand.goldLight,
    error: Color(0xFFF2A7A0),
    onError: Color(0xFF3A0A07),
    surface: Brand.panel,
    onSurface: Brand.ink,
    onSurfaceVariant: Brand.muted,
    surfaceContainerHighest: Brand.raised,
    outline: Color(0xFF8A7A55),
    outlineVariant: Brand.line,
  );
  final radius = BorderRadius.circular(14);
  final base = ThemeData(colorScheme: scheme);
  TextStyle heading(TextStyle? style) => style!.merge(Brand.serif);
  return base.copyWith(
    scaffoldBackgroundColor: Brand.navy,
    textTheme: base.textTheme.copyWith(
      headlineMedium: heading(base.textTheme.headlineMedium),
      headlineSmall: heading(base.textTheme.headlineSmall),
      titleLarge: heading(base.textTheme.titleLarge),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: Brand.navy,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: base.textTheme.titleLarge!.merge(Brand.serif),
      iconTheme: const IconThemeData(color: Brand.goldLight),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Brand.panel,
      indicatorColor: Brand.raised,
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected)
              ? Brand.gold
              : Brand.muted,
        ),
      ),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontSize: 12,
          color: states.contains(WidgetState.selected)
              ? Brand.goldLight
              : Brand.muted,
        ),
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      color: Brand.panel,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Brand.line),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: radius),
      filled: true,
      fillColor: Brand.panel,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        shape: const StadiumBorder(),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        shape: const StadiumBorder(),
      ),
    ),
  );
}
