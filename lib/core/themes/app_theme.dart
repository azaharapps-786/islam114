import 'package:flutter/material.dart';

class AppTheme {
  static const primaryColor = Color(0xFF165346);
  static const secondaryColor = Color(0xFF9A661D);

  static const monochrome = 'Black and white bordered';

  static const accents = {
    monochrome: Colors.black,
    'emerald': primaryColor,
    'indigo': Color(0xFF4C5791),
    'sandstone': Color(0xFF835732),
  };

  static final _themes = <(Brightness, String), ThemeData>{};

  static ThemeData forMode(Brightness brightness, String accent) => _themes
      .putIfAbsent((brightness, accent), () => _build(brightness, accent));

  static ThemeData _build(Brightness brightness, String accent) {
    final dark = brightness == Brightness.dark;
    final bordered = accent == monochrome;
    final ink = dark ? Colors.white : Colors.black;
    final paper = dark ? const Color(0xFF141414) : Colors.white;
    final seed = accents[accent] ?? primaryColor;
    final generated = ColorScheme.fromSeed(
      seedColor: seed,
      brightness: brightness,
    );
    final scheme = bordered
        ? ColorScheme.fromSeed(
            seedColor: ink,
            brightness: brightness,
            dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
          ).copyWith(
            primary: ink,
            onPrimary: paper,
            primaryContainer: dark
                ? const Color(0xFF303030)
                : const Color(0xFFF0F0F0),
            onPrimaryContainer: ink,
            secondaryContainer: dark
                ? const Color(0xFF303030)
                : const Color(0xFFF0F0F0),
            onSecondaryContainer: ink,
            tertiaryContainer: dark
                ? const Color(0xFF303030)
                : const Color(0xFFF0F0F0),
            onTertiaryContainer: ink,
            surface: paper,
            onSurface: ink,
            outline: ink,
            outlineVariant: ink,
          )
        : ColorScheme.fromSeed(
            seedColor: seed,
            brightness: brightness,
          ).copyWith(
            primary: dark ? generated.primary : seed,
            onPrimary: generated.onPrimary,
            primaryContainer: generated.primaryContainer,
            surface: dark ? const Color(0xFF13201C) : const Color(0xFFFFFEFA),
            surfaceContainer: dark
                ? const Color(0xFF1C2D27)
                : const Color(0xFFF0F2E9),
            surfaceContainerLow: dark
                ? const Color(0xFF182721)
                : const Color(0xFFF6F6EF),
            outlineVariant: dark
                ? const Color(0xFF3B4F46)
                : const Color(0xFFDBE2D7),
            secondary: dark ? const Color(0xFFF2D298) : secondaryColor,
            secondaryContainer: dark
                ? const Color(0xFF4B3B25)
                : const Color(0xFFF6EBD8),
          );
    return ThemeData(
      brightness: brightness,
      colorScheme: scheme,
      fontFamily: 'Lato',
      scaffoldBackgroundColor: bordered
          ? paper
          : dark
          ? const Color(0xFF101B17)
          : const Color(0xFFF7F8F2),
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: bordered
            ? Border(bottom: BorderSide(color: ink, width: 1.5))
            : null,
        titleTextStyle: TextStyle(
          fontFamily: 'Lato',
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: scheme.onSurface,
        ),
      ),
      cardTheme: CardThemeData(
        margin: EdgeInsets.zero,
        color: scheme.surface,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: scheme.outlineVariant,
            width: bordered ? 1.5 : 1,
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(
            color: scheme.outlineVariant,
            width: bordered ? 1.5 : 1,
          ),
        ),
      ),
      outlinedButtonTheme: bordered
          ? OutlinedButtonThemeData(
              style: OutlinedButton.styleFrom(
                side: BorderSide(color: ink, width: 1.5),
              ),
            )
          : null,
      navigationBarTheme: NavigationBarThemeData(
        height: 72,
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
        labelTextStyle: const WidgetStatePropertyAll(
          TextStyle(
            fontFamily: 'Lato',
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
    );
  }
}
