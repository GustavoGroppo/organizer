import 'package:flutter/material.dart';

class AxisColors {
  AxisColors._();

  // Pure Black & Obsidian Terminal Surfaces
  static const Color bgCanvas = Color(0xFF000000);
  static const Color bgRail = Color(0xFF040507);
  static const Color surface1 = Color(0xFF090B0F);
  static const Color surface2 = Color(0xFF0F1218);
  static const Color surface3 = Color(0xFF151922);

  // Sharp Hairline Borders
  static const Color border = Color(0xFF1A1E28);
  static const Color borderStrong = Color(0xFF282E3D);

  // Typography
  static const Color textPrimary = Color(0xFFF1F5F9);
  static const Color textSecondary = Color(0xFF94A3B8);
  static const Color textMuted = Color(0xFF64748B);

  // Technological Neon Blue Accents
  static const Color neonBlue = Color(0xFF00C2FF);
  static const Color neonBlueGlow = Color(0xFF0284C7);
  static const Color neonBlueSoft = Color(0x1C00C2FF);
  static const Color neonBlueBorder = Color(0x4700C2FF);

  // Muted Institutional Semantic Colors (Verde = Bom / Vermelho = Ruim)
  static const Color emerald = Color(0xFF22B573);
  static const Color emeraldSoft = Color(0x1A22B573);
  static const Color rose = Color(0xFFE05263);
  static const Color roseSoft = Color(0x1AE05263);

  // Supporting Telemetry Colors
  static const Color teal = Color(0xFF149E8E);
  static const Color tealSoft = Color(0x1A149E8E);
  static const Color sky = Color(0xFF38BDF8);
  static const Color skySoft = Color(0x1A38BDF8);
  static const Color amber = Color(0xFFD99B26);
  static const Color amberSoft = Color(0x1AD99B26);
  static const Color coral = Color(0xFFE56B79);
  static const Color slate = Color(0xFF94A3B8);

  // Curated Cool Technical Palette (sem cores berrantes)
  static const List<String> categoryPaletteHex = [
    '#00C2FF', // Neon Cyan-Blue
    '#38BDF8', // Electric Sky
    '#22B573', // Muted Emerald
    '#149E8E', // Institutional Teal
    '#60A5FA', // Cool Blue
    '#D99B26', // Muted Amber
    '#E05263', // Muted Crimson
    '#0284C7', // Deep Ocean Blue
    '#2DD4BF', // Soft Aqua
    '#64748B', // Steel Slate
    '#475569', // Graphite
    '#94A3B8', // Silver
  ];

  static Color fromHex(String hex) {
    final cleaned = hex.replaceAll('#', '').trim();
    if (cleaned.length == 6) {
      return Color(int.parse('FF$cleaned', radix: 16));
    }
    if (cleaned.length == 8) {
      return Color(int.parse(cleaned, radix: 16));
    }
    return neonBlue;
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
        primary: AxisColors.neonBlue,
        onPrimary: Colors.black,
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
          borderRadius: BorderRadius.circular(12),
          side: const BorderSide(color: AxisColors.border, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AxisColors.surface1,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AxisColors.borderStrong, width: 1),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AxisColors.surface1,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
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
          borderRadius: BorderRadius.circular(9),
          borderSide: const BorderSide(color: AxisColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: const BorderSide(color: AxisColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: const BorderSide(color: AxisColors.neonBlue, width: 1.4),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(9),
          borderSide: const BorderSide(color: AxisColors.rose),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AxisColors.neonBlueGlow,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 13),
          textStyle:
              const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AxisColors.textPrimary,
          side: const BorderSide(color: AxisColors.borderStrong),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          textStyle:
              const TextStyle(fontWeight: FontWeight.w500, fontSize: 13.5),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AxisColors.neonBlue,
          textStyle:
              const TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AxisColors.surface2,
        selectedColor: AxisColors.neonBlueSoft,
        side: const BorderSide(color: AxisColors.border),
        labelStyle:
            const TextStyle(color: AxisColors.textSecondary, fontSize: 12.5),
        secondaryLabelStyle:
            const TextStyle(color: AxisColors.neonBlue, fontSize: 12.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AxisColors.surface2,
        contentTextStyle:
            const TextStyle(color: AxisColors.textPrimary, fontSize: 13.5),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
          side: const BorderSide(color: AxisColors.neonBlueBorder),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AxisColors.bgRail,
        indicatorColor: AxisColors.neonBlueSoft,
        surfaceTintColor: Colors.transparent,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              color: AxisColors.neonBlue,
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
            return const IconThemeData(color: AxisColors.neonBlue, size: 20);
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
