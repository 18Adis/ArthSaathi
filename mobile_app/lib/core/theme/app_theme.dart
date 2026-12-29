import 'package:material_ui/material_ui.dart';

/// Central design tokens shared by the old screens and the 2.0 components.
class AppTheme {
  AppTheme._();

  static const burgundy = Color(0xFFA42B2E);
  static const wine = Color(0xFF791529);
  static const navy = Color(0xFF181D2A);
  static const royalNavy = Color(0xFF153A63); // Retained for existing screens.
  static const background = Color(0xFFF7F3EF);
  static const surface = Color(0xFFFFFCF8);
  static const rose = Color(0xFFF3E3E0);
  static const outline = Color(0xFFE4D9D1);
  static const muted = Color(0xFF695B56);
  static const success = Color(0xFF38753C);
  static const successSurface = Color(0xFFEAF0DF);

  static final ThemeData lightTheme = _build(false);
  static final ThemeData highContrastTheme = _build(true);

  static ThemeData _build(bool highContrast) {
    final scheme = highContrast
        ? const ColorScheme.highContrastLight()
        : ColorScheme.fromSeed(
            seedColor: burgundy,
            primary: burgundy,
            onPrimary: Colors.white,
            secondary: navy,
            onSecondary: Colors.white,
            primaryContainer: rose,
            onPrimaryContainer: wine,
            surface: surface,
            onSurface: navy,
            onSurfaceVariant: muted,
            outline: outline,
            error: const Color(0xFF982334),
          );
    final base = ThemeData(useMaterial3: true, colorScheme: scheme);
    final typography = base.textTheme.copyWith(
      headlineLarge: base.textTheme.headlineLarge?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.9,
      ),
      headlineSmall: base.textTheme.headlineSmall?.copyWith(
        fontWeight: FontWeight.w800,
        letterSpacing: -0.6,
      ),
      titleLarge: base.textTheme.titleLarge?.copyWith(
        fontWeight: FontWeight.w800,
      ),
      titleMedium: base.textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.w700,
      ),
      labelLarge: base.textTheme.labelLarge?.copyWith(
        fontWeight: FontWeight.w700,
      ),
    );
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: scheme.outline),
    );
    return base.copyWith(
      scaffoldBackgroundColor: highContrast ? Colors.white : background,
      textTheme: typography,
      appBarTheme: AppBarTheme(
        backgroundColor: highContrast ? Colors.white : background,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: typography.titleLarge?.copyWith(
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        color: scheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: scheme.outline),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          side: BorderSide(color: scheme.outline),
          shape: const StadiumBorder(),
        ),
      ),
      inputDecorationTheme: InputDecorationThemeData(
        filled: true,
        fillColor: scheme.surface,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: highContrast ? Colors.white : background,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.primaryContainer,
        elevation: 0,
        height: 72,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => TextStyle(
            fontSize: 12,
            fontWeight: states.contains(WidgetState.selected)
                ? FontWeight.w700
                : FontWeight.w500,
          ),
        ),
      ),
      dividerTheme: DividerThemeData(color: scheme.outline, thickness: 1),
    );
  }
}
