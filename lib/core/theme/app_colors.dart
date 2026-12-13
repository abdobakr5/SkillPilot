import 'package:flutter/material.dart';

class AppColors {
  AppColors._();

  // SkillPilot Dark-Navy & Electric-Blue Theme Tokens (from Figma)
  static const Color background = Color(0xFF0B1220);       // Deep Dark Navy
  static const Color surfaceCard = Color(0xFF111A2E);      // Elevated Navy Card
  static const Color surface = Color(0xFF111A2E);          // Elevated surface
  static const Color surfaceElevated = Color(0xFF172338);  // Nested / Input Surface
  static const Color primary = Color(0xFF2563EB);          // Electric Blue Accent
  static const Color secondary = Color(0xFFFBBF24);        // Bright Amber / Gold
  static const Color tertiary = Color(0xFFF43F5E);         // Vivid Coral
  static const Color textPrimary = Color(0xFFE6EAF2);      // Crisp Off-White
  static const Color textSecondary = Color(0xFF9AA7BD);    // Muted Slate Gray
  static const Color textMuted = Color(0xFF66738C);        // Subtle Placeholder Gray
  static const Color border = Color(0xFF24324A);           // Subtle Navy Border
  static const Color hoverBorder = Color(0xFF3A4B69);      // Hover / Focus Border
  static const Color glowColor = Color(0x662563EB);        // Ambient Electric Blue Glow

  // Secondary palettes
  static const Color primaryLight = Color(0xFF60A5FA);
  static const Color primaryDark = Color(0xFF1D4ED8);

  // Neutral & feedback
  static const Color success = Color(0xFF22C55E);
  static const Color accentSuccess = Color(0xFF22C55E);
  static const Color error = Color(0xFFF43F5E);
  static const Color accentError = Color(0xFFF43F5E);
  static const Color warning = Color(0xFFFBBF24);
  static const Color info = Color(0xFF38BDF8);
  static const Color divider = Color(0xFF24324A);
}
