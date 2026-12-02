import 'package:flutter/material.dart';

class AxisColors {
  AxisColors._();

  // Deep Executive Dark Surfaces (Obsidian + Dark Indigo)
  static const Color bgCanvas = Color(0xFF06060B);
  static const Color bgRail = Color(0xFF090910);
  static const Color surface1 = Color(0xFF0E0F18);
  static const Color surface2 = Color(0xFF151624);
  static const Color surface3 = Color(0xFF1D1F33);

  // Hairline Tech Borders
  static const Color border = Color(0xFF23253D);
  static const Color borderStrong = Color(0xFF343759);

  // Typography
  static const Color textPrimary = Color(0xFFF3F4F8);
  static const Color textSecondary = Color(0xFFA1A7C2);
  static const Color textMuted = Color(0xFF6B7294);

  // Brand Neon Purple (Tecnológico & Executivo)
  static const Color purple = Color(0xFFA855F7);
  static const Color purpleGlow = Color(0xFF7C3AED);
  static const Color purpleSoft = Color(0x24A855F7);
  static const Color purpleBorder = Color(0x55A855F7);

  // Semantic Performance Colors (Verde = Bom / Vermelho = Ruim)
  static const Color emerald = Color(0xFF10E589);
  static const Color emeraldSoft = Color(0x1F10E589);
  static const Color rose = Color(0xFFFF3B5C);
  static const Color roseSoft = Color(0x1FFF3B5C);

  // Supporting Telemetry Colors
  static const Color teal = Color(0xFF14B8A6);
  static const Color tealSoft = Color(0x1F14B8A6);
  static const Color sky = Color(0xFF38BDF8);
  static const Color skySoft = Color(0x1F38BDF8);
  static const Color amber = Color(0xFFFFB020);
  static const Color amberSoft = Color(0x1FFFB020);
  static const Color coral = Color(0xFFFF5C7A);
  static const Color slate = Color(0xFF94A3B8);

  // Paleta neon/tecnológica para categorias e gráficos
  static const List<String> categoryPaletteHex = [
    '#A855F7', // Neon Purple
    '#38BDF8', // Electric Cyan
    '#10E589', // Vibrant Green
    '#FF3B5C', // Neon Red
    '#FFB020', // Amber
    '#14B8A6', // Teal
    '#C084FC', // Soft Violet
    '#0EA5E9', // Sky Blue
    '#FB7185', // Coral
    '#22C55E', // Pure Green
    '#F97316', // Orange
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
    return purple;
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
        primary: AxisColors.purple,
        onPrimary: Colors.white,
        secondary: AxisColors.emerald,
        onSecondary: Color(0xFF041C14),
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
          borderRadius: BorderRadius.circular(16),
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
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        labelStyle:
            const TextStyle(color: AxisColors.textSecondary, fontSize: 13),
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
          borderSide: const BorderSide(color: AxisColors.purple, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AxisColors.rose),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AxisColors.purpleGlow,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          textStyle:
              const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AxisColors.textPrimary,
          side: const BorderSide(color: AxisColors.borderStrong),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          textStyle:
              const TextStyle(fontWeight: FontWeight.w500, fontSize: 13.5),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AxisColors.purple,
          textStyle:
              const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AxisColors.surface2,
        selectedColor: AxisColors.purpleSoft,
        side: const BorderSide(color: AxisColors.border),
        labelStyle:
            const TextStyle(color: AxisColors.textSecondary, fontSize: 12.5),
        secondaryLabelStyle:
            const TextStyle(color: AxisColors.purple, fontSize: 12.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AxisColors.surface2,
        contentTextStyle:
            const TextStyle(color: AxisColors.textPrimary, fontSize: 13.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AxisColors.purpleBorder),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AxisColors.bgRail,
        indicatorColor: AxisColors.purpleSoft,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: AxisColors.purple,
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
            return const IconThemeData(color: AxisColors.purple, size: 20);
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
