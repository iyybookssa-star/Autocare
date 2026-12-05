/// Application Material 3 color tokens and light/dark theme builders.
library;

import 'package:flutter/material.dart';

/// Design-system color constants shared across screens and status indicators.
class AppColors {
  AppColors._();

  /// Primary brand blue used for key actions, FABs, and active highlights.
  static const brand = Color(0xFF1565C0);

  /// Darker primary blue used for high-contrast headers and active states.
  static const primary = Color(0xFF004D99);

  /// Foreground color for overdue reminder indicators.
  static const overdueFg = Color(0xFFC62828);

  /// Container background color for overdue reminder indicators.
  static const overdueBg = Color(0xFFFFEBEE);

  /// Foreground color for due-soon reminder indicators.
  static const soonFg = Color(0xFFB45309);

  /// Container background color for due-soon reminder indicators.
  static const soonBg = Color(0xFFFFF8E1);

  /// Foreground color for healthy / completed status indicators.
  static const okFg = Color(0xFF2E7D32);

  /// Container background color for healthy / completed status indicators.
  static const okBg = Color(0xFFE8F5E9);

  /// Foreground color for scheduled upcoming reminder indicators.
  static const upcomingFg = Color(0xFF1565C0);

  /// Container background color for scheduled upcoming reminder indicators.
  static const upcomingBg = Color(0xFFE3F2FD);
}

/// Returns the explicit light [ColorScheme] derived from the AutoCare design tokens.
ColorScheme _lightScheme() => const ColorScheme(
      brightness: Brightness.light,
      primary: Color(0xFF004D99),
      onPrimary: Colors.white,
      primaryContainer: Color(0xFF1565C0),
      onPrimaryContainer: Color(0xFFDAE5FF),
      secondary: Color(0xFF4C616C),
      onSecondary: Colors.white,
      secondaryContainer: Color(0xFFCFE6F2),
      onSecondaryContainer: Color(0xFF526772),
      tertiary: Color(0xFF005281),
      onTertiary: Colors.white,
      tertiaryContainer: Color(0xFF006BA6),
      onTertiaryContainer: Color(0xFFD2E7FF),
      error: Color(0xFFBA1A1A),
      onError: Colors.white,
      errorContainer: Color(0xFFFFDAD6),
      onErrorContainer: Color(0xFF93000A),
      surface: Color(0xFFF7F9FB),
      onSurface: Color(0xFF191C1E),
      onSurfaceVariant: Color(0xFF424752),
      surfaceDim: Color(0xFFD8DADC),
      surfaceBright: Color(0xFFF7F9FB),
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: Color(0xFFF2F4F6),
      surfaceContainer: Color(0xFFECEEF0),
      surfaceContainerHigh: Color(0xFFE6E8EA),
      surfaceContainerHighest: Color(0xFFE0E3E5),
      outline: Color(0xFF727783),
      outlineVariant: Color(0xFFC2C6D4),
      inverseSurface: Color(0xFF2D3133),
      onInverseSurface: Color(0xFFEFF1F3),
      inversePrimary: Color(0xFFA9C7FF),
      surfaceTint: Color(0xFF005DB7),
      primaryFixed: Color(0xFFD6E3FF),
      primaryFixedDim: Color(0xFFA9C7FF),
      onPrimaryFixed: Color(0xFF001B3D),
      onPrimaryFixedVariant: Color(0xFF00468C),
    );

/// Builds the Material 3 [ThemeData] for the requested [brightness].
///
/// Uses the custom design-token scheme for [Brightness.light] and a seeded
/// dark scheme for [Brightness.dark]. Has no side effects.
ThemeData buildTheme(Brightness brightness) {
  final scheme = brightness == Brightness.light
      ? _lightScheme()
      : ColorScheme.fromSeed(
          seedColor: AppColors.brand,
          brightness: Brightness.dark,
        );
  final base = ThemeData(colorScheme: scheme, useMaterial3: true);
  final text = base.textTheme.apply(
    bodyColor: scheme.onSurface,
    displayColor: scheme.onSurface,
  );
  return base.copyWith(
    scaffoldBackgroundColor: scheme.surface,
    textTheme: text.copyWith(
      headlineSmall: text.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
      titleLarge: text.titleLarge?.copyWith(fontWeight: FontWeight.w600),
      titleMedium: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: Colors.black12,
      titleTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: scheme.surfaceContainerLow,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: const BorderSide(color: AppColors.brand, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: scheme.error),
      ),
      hintStyle: TextStyle(color: scheme.outline),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColors.brand,
      foregroundColor: Colors.white,
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: AppColors.brand,
        foregroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: scheme.surface,
      surfaceTintColor: Colors.transparent,
      indicatorColor: Colors.transparent,
      elevation: 3,
      shadowColor: Colors.black26,
      iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
            color: s.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant,
          )),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: s.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant,
          )),
    ),
    chipTheme: base.chipTheme.copyWith(
      shape: const StadiumBorder(),
      side: BorderSide.none,
    ),
    dividerTheme: DividerThemeData(
      color: scheme.outlineVariant.withOpacity(0.4),
      thickness: 1,
      space: 1,
    ),
  );
}
