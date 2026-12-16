import 'package:flutter/material.dart';

abstract final class HamsatColors {
  static const background = Color(0xFF120E0A);
  static const gold = Color(0xFFC9A45C);
}

abstract final class HamsatTheme {
  static ThemeData get dark => ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: HamsatColors.background,
        colorScheme: const ColorScheme.dark(
          primary: HamsatColors.gold,
          surface: HamsatColors.background,
        ),
      );
}
