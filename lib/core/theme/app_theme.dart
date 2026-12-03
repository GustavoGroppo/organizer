import 'package:flutter/material.dart';

class AxisSpace {
  AxisSpace._();

  static const double xs = 4.0;
  static const double sm = 8.0;
  static const double md = 12.0;
  static const double lg = 16.0;
  static const double xl = 24.0;
  static const double xxl = 32.0;
}

class AxisRadius {
  AxisRadius._();

  static const double sm = 4.0; // chips, tags, compact bars
  static const double md = 6.0; // inputs, buttons, badges
  static const double lg = 8.0; // cards, dialogs, sheets
}

class AxisColors {
  AxisColors._();

  // Dark Graphite Canvas & 3-Step Surfaces (Bloomberg / Linear / Mercury)
  static const Color bgCanvas = Color(0xFF0E1116);
  static const Color bgRail = Color(0xFF10141A);
  static const Color surface1 = Color(0xFF12161C);
  static const Color surface2 = Color(0xFF171C24);
  static const Color surface3 = Color(0xFF1D232C);

  // Subtle 1px Borders
  static const Color border = Color(0xFF232A34);
  static const Color borderStrong = Color(0xFF323B48);

  // Typography Hierarchy
  static const Color textPrimary = Color(0xFFE6EAF0);
  static const Color textSecondary = Color(0xFF9AA4B2);
  static const Color textMuted = Color(0xFF6B7686);

  // Single Desaturated Accent Color (Teal-Slate #3DA5C4)
  static const Color accent = Color(0xFF3DA5C4);
  static const Color accentSoft = Color(0x1E3DA5C4);
  static const Color accentBorder = Color(0x473DA5C4);

  // Strict Financial Semantics (Gain/Paid = Emerald, Loss/Overdue = Rose, Alert = Amber)
  static const Color emerald = Color(0xFF2FAE7B);
  static const Color emeraldSoft = Color(0x1A2FAE7B);
  static const Color rose = Color(0xFFD9534F);
  static const Color roseSoft = Color(0x1AD9534F);
  static const Color amber = Color(0xFFC99A2E);
  static const Color amberSoft = Color(0x1AC99A2E);
  static const Color slate = Color(0xFF7B8797);


  // Harmonious Desaturated Category Palette (no rainbow)
  static const List<String> categoryPaletteHex = [
    '#3DA5C4',
    '#5B8DB8',
    '#4D9A8B',
    '#6C8EAD',
    '#7B9095',
    '#C99A2E',
    '#B87356',
    '#8594A6',
    '#4E7E94',
    '#6A8E7F',
  ];

  static Color fromHex(String hex) {
    final cleaned = hex.replaceAll('#', '').trim();
    if (cleaned.length == 6) {
      return Color(int.parse('FF$cleaned', radix: 16));
    }
    if (cleaned.length == 8) {
      return Color(int.parse(cleaned, radix: 16));
    }
    return accent;
  }
}

class AxisTheme {
  AxisTheme._();

  static const String fontSans = 'IBMPlexSans';
  static const String fontMono = 'IBMPlexMono';

  static const TextStyle numericStyle = TextStyle(
    fontFamily: fontMono,
    fontFeatures: [FontFeature.tabularFigures()],
  );

  static TextStyle mono({
    double size = 13,
    FontWeight weight = FontWeight.w500,
    Color color = AxisColors.textPrimary,
    double? letterSpacing,
    double? height,
  }) {
    return TextStyle(
      fontFamily: fontMono,
      fontSize: size,
      fontWeight: weight,
      color: color,
      letterSpacing: letterSpacing,
      height: height,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
  }

  static TextStyle capsLabel({
    Color color = AxisColors.textMuted,
    double size = 11,
  }) {
    return TextStyle(
      fontFamily: fontSans,
      fontSize: size,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.6,
      color: color,
    );
  }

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
        primary: AxisColors.accent,
        onPrimary: Color(0xFF0A1014),
        secondary: AxisColors.accent,
        onSecondary: Color(0xFF0A1014),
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
          fontFamily: fontSans,
          color: AxisColors.textPrimary,
          fontSize: 16,
          fontWeight: FontWeight.w600,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: AxisColors.surface1,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AxisRadius.lg),
          side: const BorderSide(color: AxisColors.border, width: 1),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: AxisColors.surface1,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AxisRadius.lg),
          side: const BorderSide(color: AxisColors.borderStrong, width: 1),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        backgroundColor: AxisColors.surface1,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius:
              BorderRadius.vertical(top: Radius.circular(AxisRadius.lg)),
          side: BorderSide(color: AxisColors.border, width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AxisColors.surface2,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: AxisSpace.md,
          vertical: AxisSpace.md,
        ),
        labelStyle: const TextStyle(
          fontFamily: fontSans,
          color: AxisColors.textSecondary,
          fontSize: 12.5,
        ),
        hintStyle: const TextStyle(
          fontFamily: fontSans,
          color: AxisColors.textMuted,
          fontSize: 12.5,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AxisRadius.md),
          borderSide: const BorderSide(color: AxisColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AxisRadius.md),
          borderSide: const BorderSide(color: AxisColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AxisRadius.md),
          borderSide: const BorderSide(color: AxisColors.accent, width: 1.2),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(AxisRadius.md),
          borderSide: const BorderSide(color: AxisColors.rose),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AxisColors.accent,
          foregroundColor: const Color(0xFF0A1014),
          elevation: 0,
          shadowColor: Colors.transparent,
          padding: const EdgeInsets.symmetric(
            horizontal: AxisSpace.lg,
            vertical: AxisSpace.md,
          ),
          textStyle: const TextStyle(
            fontFamily: fontSans,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AxisRadius.md),
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: AxisColors.textPrimary,
          side: const BorderSide(color: AxisColors.borderStrong, width: 1),
          elevation: 0,
          padding: const EdgeInsets.symmetric(
            horizontal: AxisSpace.lg,
            vertical: AxisSpace.md,
          ),
          textStyle: const TextStyle(
            fontFamily: fontSans,
            fontWeight: FontWeight.w500,
            fontSize: 13,
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AxisRadius.md),
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: AxisColors.accent,
          textStyle: const TextStyle(
            fontFamily: fontSans,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: AxisColors.surface2,
        selectedColor: AxisColors.accentSoft,
        side: const BorderSide(color: AxisColors.border),
        labelStyle: const TextStyle(
          fontFamily: fontSans,
          color: AxisColors.textSecondary,
          fontSize: 12,
        ),
        secondaryLabelStyle: const TextStyle(
          fontFamily: fontSans,
          color: AxisColors.accent,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AxisRadius.sm),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        backgroundColor: AxisColors.surface2,
        elevation: 0,
        contentTextStyle: const TextStyle(
          fontFamily: fontSans,
          color: AxisColors.textPrimary,
          fontSize: 13,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AxisRadius.md),
          side: const BorderSide(color: AxisColors.borderStrong),
        ),
        behavior: SnackBarBehavior.floating,
      ),
      dividerTheme: const DividerThemeData(
        color: AxisColors.border,
        thickness: 1,
        space: AxisSpace.lg,
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AxisColors.bgRail,
        indicatorColor: AxisColors.accentSoft,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const TextStyle(
              fontFamily: fontSans,
              color: AxisColors.accent,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            );
          }
          return const TextStyle(
            fontFamily: fontSans,
            color: AxisColors.textMuted,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return const IconThemeData(color: AxisColors.accent, size: 19);
          }
          return const IconThemeData(color: AxisColors.textMuted, size: 19);
        }),
      ),
      textTheme: base.textTheme
          .apply(
            fontFamily: fontSans,
            bodyColor: AxisColors.textSecondary,
            displayColor: AxisColors.textPrimary,
          )
          .copyWith(
            headlineMedium: const TextStyle(
              fontFamily: fontSans,
              color: AxisColors.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.3,
            ),
            titleLarge: const TextStyle(
              fontFamily: fontSans,
              color: AxisColors.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w600,
              letterSpacing: -0.2,
            ),
            titleMedium: const TextStyle(
              fontFamily: fontSans,
              color: AxisColors.textPrimary,
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
            bodyMedium: const TextStyle(
              fontFamily: fontSans,
              color: AxisColors.textSecondary,
              fontSize: 13,
              height: 1.4,
            ),
            bodySmall: const TextStyle(
              fontFamily: fontSans,
              color: AxisColors.textMuted,
              fontSize: 11.5,
            ),
          ),
    );
  }
}
