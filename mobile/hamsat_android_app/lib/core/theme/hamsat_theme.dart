import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

abstract final class HamsatColors {
  // HAMSAT warm dark identity: deep brown, bronze and metallic gold; no purple.
  static const background = Color(0xFF120E0A);
  static const scaffoldTop = Color(0xFF170D05);
  static const surface = Color(0xFF24180F);
  static const surfaceDeep = Color(0xFF100802);
  static const border = Color(0xFF75552A);
  static const borderStrong = Color(0xFFF6C52D);
  static const gold = Color(0xFFF6C52D);
  static const goldDeep = Color(0xFFC58C19);
  static const goldLight = Color(0xFFFFE083);
  static const text = Color(0xFFFFFFFF);
  static const muted = Color(0xFFB7A184);
  static const paleGold = Color(0xFFFFE7A8);
  // Retained names for compatibility with existing widgets; values follow HAMSAT's warm palette.
  static const purplePrimary = Color(0xFF0F766E);
  static const purpleNeon = Color(0xFF1D4D55);
  static const purpleDark = Color(0xFF6B4B2E);

  static const LinearGradient metallicGoldGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [goldLight, gold, goldDeep],
    stops: [0.0, 0.5, 1.0],
  );

  static const LinearGradient royalPurpleGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [purpleNeon, purplePrimary, purpleDark],
  );

  static const List<BoxShadow> goldGlow = [
    BoxShadow(
      color: Color(0x66F5B727),
      blurRadius: 12,
      spreadRadius: 1,
    ),
  ];
}

abstract final class HamsatTheme {
  static ThemeData get dark {
    final scheme = const ColorScheme.dark(
      primary: HamsatColors.gold,
      secondary: HamsatColors.purplePrimary,
      surface: HamsatColors.surface,
      onPrimary: Color(0xFF171109),
      onSecondary: Color(0xFFFFFFFF),
      onSurface: HamsatColors.text,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      textTheme: GoogleFonts.cairoTextTheme(ThemeData.dark().textTheme),
      scaffoldBackgroundColor: HamsatColors.background,
      colorScheme: scheme,
      dividerColor: HamsatColors.border.withValues(alpha: .65),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: HamsatColors.surface,
        contentTextStyle: const TextStyle(
          color: HamsatColors.paleGold,
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        actionTextColor: HamsatColors.gold,
        disabledActionTextColor: HamsatColors.muted,
        elevation: 8,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: HamsatColors.gold.withValues(alpha: .35)),
        ),
        insetPadding: const EdgeInsets.fromLTRB(16, 8, 16, 104),
      ),
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: HamsatColors.gold,
        selectionColor: Color(0x66F5B727),
        selectionHandleColor: HamsatColors.gold,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: HamsatColors.background,
        foregroundColor: HamsatColors.text,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: HamsatColors.goldLight,
          fontSize: 22,
          fontWeight: FontWeight.bold,
        ),
      ),
      cardTheme: CardThemeData(
        color: HamsatColors.surface,
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: HamsatColors.border.withValues(alpha: .30), width: 1),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: HamsatColors.surfaceDeep,
        labelStyle: const TextStyle(color: HamsatColors.muted),
        hintStyle: const TextStyle(color: HamsatColors.muted),
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: HamsatColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: HamsatColors.border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: HamsatColors.gold, width: 1.4),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: HamsatColors.gold,
          foregroundColor: const Color(0xFF08080A),
          textStyle: const TextStyle(fontWeight: FontWeight.w800),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: HamsatColors.paleGold,
          side: const BorderSide(color: HamsatColors.border),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: HamsatColors.surface,
        selectedColor: HamsatColors.gold,
        disabledColor: HamsatColors.surfaceDeep,
        secondarySelectedColor: HamsatColors.goldDeep,
        labelStyle: const TextStyle(color: HamsatColors.paleGold),
        secondaryLabelStyle: const TextStyle(color: Color(0xFF08080A)),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        side: const BorderSide(color: HamsatColors.border),
        shape: const StadiumBorder(),
      ),
    );
  }
}
