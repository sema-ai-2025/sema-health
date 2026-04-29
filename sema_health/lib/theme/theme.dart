import 'package:flutter/material.dart';
import 'tokens.dart';

class SemaTheme {
  SemaTheme._();

  /// System font is intentional:
  /// • iOS  → SF Pro (real Apple DNA, the app's design target)
  /// • Android → Roboto (the closest neutral on platform)
  /// Letter-spacing and weights are tuned for both so the rhythm is
  /// preserved across platforms without bundling assets at runtime.
  static const _ink = SemaColors.ink;
  static const _mid = SemaColors.inkMid;
  static const _muted = SemaColors.inkMuted;

  static const TextTheme _text = TextTheme(
    displayLarge: TextStyle(
      fontSize: 38, height: 1.08,
      fontWeight: FontWeight.w600, letterSpacing: -1.4, color: _ink,
    ),
    displayMedium: TextStyle(
      fontSize: 30, height: 1.12,
      fontWeight: FontWeight.w600, letterSpacing: -0.9, color: _ink,
    ),
    headlineLarge: TextStyle(
      fontSize: 24, height: 1.18,
      fontWeight: FontWeight.w600, letterSpacing: -0.5, color: _ink,
    ),
    headlineMedium: TextStyle(
      fontSize: 19, height: 1.25,
      fontWeight: FontWeight.w600, letterSpacing: -0.3, color: _ink,
    ),
    titleLarge: TextStyle(
      fontSize: 17, height: 1.3,
      fontWeight: FontWeight.w600, letterSpacing: -0.15, color: _ink,
    ),
    titleMedium: TextStyle(
      fontSize: 15, height: 1.35,
      fontWeight: FontWeight.w600, letterSpacing: -0.1, color: _ink,
    ),
    bodyLarge: TextStyle(
      fontSize: 15.5, height: 1.5,
      fontWeight: FontWeight.w400, letterSpacing: -0.1, color: _ink,
    ),
    bodyMedium: TextStyle(
      fontSize: 13.5, height: 1.45,
      fontWeight: FontWeight.w400, letterSpacing: -0.05, color: _mid,
    ),
    labelLarge: TextStyle(
      fontSize: 14, height: 1.2,
      fontWeight: FontWeight.w600, letterSpacing: 0.0, color: _ink,
    ),
    labelMedium: TextStyle(
      fontSize: 12, height: 1.2,
      fontWeight: FontWeight.w500, letterSpacing: 0.0, color: _muted,
    ),
  );

  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      scaffoldBackgroundColor: SemaColors.bg,
      colorScheme: const ColorScheme.light(
        primary: SemaColors.forest,
        onPrimary: Colors.white,
        secondary: SemaColors.coffee,
        onSecondary: Colors.white,
        surface: SemaColors.bg,
        onSurface: SemaColors.ink,
        error: SemaColors.danger,
      ),
      textTheme: _text,
      iconTheme: const IconThemeData(color: SemaColors.ink, size: 22),
      dividerTheme: const DividerThemeData(
        color: SemaColors.hairline, thickness: 1, space: 1,
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.iOS:     CupertinoPageTransitionsBuilder(),
          TargetPlatform.android: CupertinoPageTransitionsBuilder(),
          TargetPlatform.macOS:   CupertinoPageTransitionsBuilder(),
        },
      ),
      splashFactory: NoSplash.splashFactory,
      highlightColor: SemaColors.cardSoft,
    );
  }
}
