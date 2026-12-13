import 'package:flutter/material.dart';

// The same palette as the web app.
ThemeData appTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme = ColorScheme(
    brightness: brightness,
    primary: Color(dark ? 0xFFB9B1F0 : 0xFF3D3580),
    onPrimary: Color(dark ? 0xFF1C1740 : 0xFFFFFFFF),
    secondary: Color(dark ? 0xFFE9B765 : 0xFF8A5A0B),
    onSecondary: Color(dark ? 0xFF2B1B00 : 0xFFFFFFFF),
    error: Color(dark ? 0xFFF2A7A0 : 0xFFA12A22),
    onError: Color(dark ? 0xFF3A0A07 : 0xFFFFFFFF),
    surface: Color(dark ? 0xFF1C1B26 : 0xFFFFFFFF),
    onSurface: Color(dark ? 0xFFEDEBF5 : 0xFF1C1B29),
    onSurfaceVariant: Color(dark ? 0xFFB6B3C8 : 0xFF54526A),
    surfaceContainerHighest: Color(dark ? 0xFF272536 : 0xFFF2EEE6),
    outline: Color(dark ? 0xFF6D6985 : 0xFF8A8599),
    outlineVariant: Color(dark ? 0xFF35324A : 0xFFE2DCCF),
  );
  final radius = BorderRadius.circular(10);
  return ThemeData(
    colorScheme: scheme,
    scaffoldBackgroundColor: Color(dark ? 0xFF121119 : 0xFFF9F7F3),
    cardTheme: CardThemeData(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      color: scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.outlineVariant),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      border: OutlineInputBorder(borderRadius: radius),
      filled: true,
      fillColor: scheme.surface,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 48),
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        shape: RoundedRectangleBorder(borderRadius: radius),
      ),
    ),
  );
}
