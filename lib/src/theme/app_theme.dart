import 'package:flutter/material.dart';

/// Ecosystem theme builder for applications and backend bridge components.
///
/// Ensures both the host application and bridge UI screens pull from the exact same
/// unified [ColorScheme] and background tokens.
class AppTheme {
  AppTheme._();

  /// Build a light [ThemeData] using seed colors and specific palette overrides.
  static ThemeData light({
    required Color primarySeed,
    Color? primary,
    Color? onPrimary,
    Color? secondary,
    Color? onSecondary,
    Color? tertiary,
    Color? onTertiary,
    Color? error,
    Color? onError,
    Color? surface,
    Color? onSurface,
    Color? scaffoldBackgroundColor,
  }) => build(
    primarySeed: primarySeed,
    primary: primary,
    onPrimary: onPrimary,
    secondary: secondary,
    onSecondary: onSecondary,
    tertiary: tertiary,
    onTertiary: onTertiary,
    error: error,
    onError: onError,
    surface: surface,
    onSurface: onSurface,
    scaffoldBackgroundColor: scaffoldBackgroundColor,
    brightness: Brightness.light,
  );

  /// Build a dark [ThemeData] using seed colors and specific palette overrides.
  static ThemeData dark({
    required Color primarySeed,
    Color? primary,
    Color? onPrimary,
    Color? secondary,
    Color? onSecondary,
    Color? tertiary,
    Color? onTertiary,
    Color? error,
    Color? onError,
    Color? surface,
    Color? onSurface,
    Color? scaffoldBackgroundColor,
  }) => build(
    primarySeed: primarySeed,
    primary: primary,
    onPrimary: onPrimary,
    secondary: secondary,
    onSecondary: onSecondary,
    tertiary: tertiary,
    onTertiary: onTertiary,
    error: error,
    onError: onError,
    surface: surface,
    onSurface: onSurface,
    scaffoldBackgroundColor: scaffoldBackgroundColor,
    brightness: Brightness.dark,
  );

  /// Build a unified [ThemeData] using seed colors and specific palette overrides.
  static ThemeData build({
    required Color primarySeed,
    Color? primary,
    Color? onPrimary,
    Color? secondary,
    Color? onSecondary,
    Color? tertiary,
    Color? onTertiary,
    Color? error,
    Color? onError,
    Color? surface,
    Color? onSurface,
    Color? scaffoldBackgroundColor,
    Brightness brightness = Brightness.dark,
  }) {
    final bool isDark = brightness == Brightness.dark;

    final Color defaultSurface =
        surface ?? (isDark ? const Color(0xFF1E1E1E) : Colors.white);
    final Color defaultScaffold =
        scaffoldBackgroundColor ??
        (isDark ? const Color(0xFF121212) : const Color(0xFFF8F9FA));

    final ColorScheme colorScheme = ColorScheme.fromSeed(
      seedColor: primarySeed,
      brightness: brightness,
      primary: primary ?? primarySeed,
      onPrimary: onPrimary ?? (isDark ? Colors.black : Colors.white),
      secondary: secondary,
      onSecondary: onSecondary,
      tertiary:
          tertiary ??
          (isDark ? const Color(0xFF26A69A) : const Color(0xFF006A60)),
      onTertiary: onTertiary ?? (isDark ? Colors.black : Colors.white),
      error:
          error ?? (isDark ? const Color(0xFFEF5350) : const Color(0xFFBA1A1A)),
      onError: onError ?? (isDark ? Colors.black : Colors.white),
      surface: defaultSurface,
      onSurface: onSurface ?? (isDark ? Colors.white : const Color(0xFF1C1B1F)),
    );

    return ThemeData(
      useMaterial3: true,
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: defaultScaffold,
      cardTheme: CardThemeData(
        color: colorScheme.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(
            color: colorScheme.onSurface.withValues(
              alpha: isDark ? 0.08 : 0.12,
            ),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: isDark ? const Color(0xFF262626) : const Color(0xFFF0F0F0),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 16,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: colorScheme.onSurface.withValues(alpha: 0.12),
          ),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(
            color: colorScheme.onSurface.withValues(alpha: 0.12),
          ),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.primary, width: 2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.error),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: colorScheme.error, width: 2),
        ),
      ),
    );
  }
}
