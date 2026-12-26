import 'package:flutter/material.dart';

abstract final class HamsatColors {
  // Preserve the agreed deep, warm background while matching the web bronze/gold UI.
  static const background = Color(0xFF120E0A);
  static const scaffoldTop = Color(0xFF332615);
  static const surface = Color(0xFF251D13);
  static const surfaceDeep = Color(0xFF18130C);
  static const border = Color(0xFF6E5630);
  static const borderStrong = Color(0xFF8E713B);
  static const gold = Color(0xFFF3B73F);
  static const goldDeep = Color(0xFFC88A1E);
  static const text = Color(0xFFFFFFFF);
  static const muted = Color(0xFFA8987E);
  static const paleGold = Color(0xFFF4E7CE);
}

abstract final class HamsatTheme {
  static ThemeData get dark {
    final scheme = const ColorScheme.dark(
      primary: HamsatColors.gold,
      secondary: HamsatColors.goldDeep,
      surface: HamsatColors.surface,
      onPrimary: Color(0xFF171109),
      onSecondary: Color(0xFF171109),
      onSurface: HamsatColors.text,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: HamsatColors.background,
      colorScheme: scheme,
      dividerColor: HamsatColors.border.withValues(alpha: .65),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFF241B10),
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
        selectionColor: Color(0x66F3B73F),
        selectionHandleColor: HamsatColors.gold,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: HamsatColors.background,
        foregroundColor: HamsatColors.text,
        elevation: 0,
        centerTitle: false,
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
          foregroundColor: const Color(0xFF171109),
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
        secondaryLabelStyle: const TextStyle(color: Color(0xFF171109)),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        side: const BorderSide(color: HamsatColors.border),
        shape: const StadiumBorder(),
      ),
    );
  }
}
