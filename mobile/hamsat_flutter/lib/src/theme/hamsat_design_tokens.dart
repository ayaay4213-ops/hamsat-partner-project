import 'package:flutter/material.dart';

/// Native equivalents of the active HAMSAT web reference palette.
///
/// Source: hamsat-official/css/hamsat-reference-rebuild.css
/// Keep these values centralized; screen-specific visual ports should consume
/// these tokens rather than introducing independent approximations.
abstract final class HamsatDesignTokens {
  static const background = Color(0xFF170D05);
  static const panel = Color(0xFF302318);
  static const panel2 = Color(0xFF24180F);
  static const gold = Color(0xFFF6C52D);
  static const goldDeep = Color(0xFFC58C19);
  static const line = Color(0xFF75552A);
  static const muted = Color(0xFFB7A184);
  static const text = Color(0xFFF6E7C4);
  static const navyAccent = Color(0xFF071A35);

  static const goldGradient = LinearGradient(
    colors: [Color(0xFFFFDC55), gold, goldDeep],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const panelGradient = LinearGradient(
    colors: [panel, panel2],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
