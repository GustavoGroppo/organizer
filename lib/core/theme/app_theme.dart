import 'package:flutter/material.dart';

class AxisColors {
  AxisColors._();

  // Deep Minimalist Obsidian Surfaces (NO purple/violet tints)
  static const Color bgCanvas = Color(0xFF080A0E);
  static const Color bgRail = Color(0xFF0B0E14);
  static const Color surface1 = Color(0xFF10141C);
  static const Color surface2 = Color(0xFF171C27);
  static const Color surface3 = Color(0xFF1F2634);

  // Hairline Borders
  static const Color border = Color(0xFF1E2533);
  static const Color borderStrong = Color(0xFF2D374B);

  // Typography
  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);

  // Semantic Accents
  static const Color emerald = Color(0xFF10B981);
  static const Color emeraldSoft = Color(0x1F10B981);
  static const Color teal = Color(0xFF14B8A6);
  static const Color tealSoft = Color(0x1F14B8A6);
  static const Color sky = Color(0xFF38BDF8);
  static const Color skySoft = Color(0x1F38BDF8);
  static const Color amber = Color(0xFFF59E0B);
  static const Color amberSoft = Color(0x1FF59E0B);
  static const Color rose = Color(0xFFF43F5E);
  static const Color roseSoft = Color(0x1FF43F5E);
  static const Color coral = Color(0xFFFB7185);
  static const Color slate = Color(0xFF94A3B8);

  // Curated Category Colors (safe on dark surfaces, zero violet clichés)
  static const List<String> categoryPaletteHex = [
    '#10B981', // Emerald
    '#14B8A6', // Teal
    '#38BDF8', // Sky
    '#0EA5E9', // Ocean
    '#F59E0B', // Amber
    '#FB923C', // Orange
    '#F43F5E', // Rose
    '#EF4444', // Red
    '#84CC16', // Lime
    '#22C55E', // Green
    '#EAB308', // Yellow
    '#94A3B8', // Slate
  ];

  static Color fromHex(String hex) {
    final cleaned = hex.replaceAll('#', '').trim();
    if (cleaned.length == 6) {
      return Color(int.parse('FF$cleaned', radix: 16));
    }
    if (cleaned.length == 8) {
      return Color(int.parse(cleaned, radix: 16));
    }
    return emerald;
  }
}

class AxisTheme {
  AxisTheme._();

  static const TextStyle numericStyle = TextStyle(
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static ThemeData buildDarkTheme() {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: AxisColors.bgCanvas,
      canvasColor: AxisColors.bgRail,
      cardColor: AxisColors.surface1,
      dividerColor: AxisColors.border,
      colorScheme: const ColorScheme.dark(
        brightness: Brightness.dark,
        primary: AxisColors.emerald,
        onPrimary: Color(0xFF041C14),
        secondary: AxisColors.teal,
        onSecondary: Color(0xFF041E1C),
        surface: AxisColors.surface1,
        onSurface: AxisColors.textPrimary,
        error: AxisColors.rose,
        onError: Colors.white,
        outline: AxisColors.border,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: AxisColors.bgCanvas,
        foregroundColor: AxisColors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: AxisColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: AxisColors.surface1,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AxisColors.border, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AxisColors.surface1,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AxisColors.borderStrong, width: 1),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AxisColors.surface1,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          side: BorderSide(color: AxisColors.border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AxisColors.surface2,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        labelStyle: const TextStyle(color: AxisColors.textSecondary, fontSize: 13),
        hintStyle: const TextStyle(color: AxisColors.textMuted, fontSize: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AxisColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AxisColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AxisColors.emerald, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AxisColors.rose),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AxisColors.emerald,
          foregroundColor: const Color(0xFF041C14),
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AxisColors.textPrimary,
          side: const BorderSide(color: AxisColors.borderStrong),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          textStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AxisColors.emerald,
          textStyle: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AxisColors.surface2,
        selectedColor: AxisColors.emeraldSoft,
        side: const BorderSide(color: AxisColors.border),
        labelStyle: const TextStyle(color: AxisColors.textSecondary, fontSize: 12.5),
        secondaryLabelStyle: const TextStyle(color: AxisColors.emerald, fontSize: 12.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AxisColors.surface2,
        contentTextStyle: const TextStyle(color: AxisColors.textPrimary, fontSize: 13.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AxisColors.borderStrong),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AxisColors.bgRail,
        indicatorColor: AxisColors.emeraldSoft,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: AxisColors.emerald,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            );
          }
          return const TextStyle(
            color: AxisColors.textMuted,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: AxisColors.emerald, size: 20);
          }
          return const IconThemeData(color: AxisColors.textMuted, size: 20);
        }),
      ),
      textTheme: base.textTheme.copyWith(
        headlineMedium: const TextStyle(
          color: AxisColors.textPrimary,
          fontSize: 24,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.4,
        ),
        titleLarge: const TextStyle(
          color: AxisColors.textPrimary,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
        ),
        titleMedium: const TextStyle(
          color: AxisColors.textPrimary,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
        bodyMedium: const TextStyle(
          color: AxisColors.textSecondary,
          fontSize: 13.5,
          height: 1.4,
        ),
        bodySmall: const TextStyle(
          color: AxisColors.textMuted,
          fontSize: 12,
        ),
      ),
    );
  }
}
