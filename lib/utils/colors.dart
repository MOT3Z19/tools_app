import 'package:flutter/material.dart';

class AppColors {
  // Logo-inspired palette (gold + orange + deep charcoal)
  static const Color primary = Color(0xFFFFB703);
  static const Color secondary = Color(0xFFFF7A00);
  static const Color accent = Color(0xFFFF8C1A);

  static const Color brandDark = Color(0xFF151515);
  static const Color brandDarkSoft = Color(0xFF222222);
  static const Color brandLight = Color(0xFFFFF4D6);

  // Surfaces
  static const Color background = Color(0xFFFFF7E8);
  static const Color cardBackground = Colors.white;

  // Text
  static const Color textPrimary = Color(0xFF1A1A1A);
  static const Color textSecondary = Color(0xFF686868);
  static const Color textLight = Colors.white;

  // Tool colors (same family for visual consistency)
  static const Color scannerColor = Color(0xFFFFA000);
  static const Color calculatorColor = Color(0xFFFF8C1A);
  static const Color flashlightColor = Color(0xFFFFC107);
  static const Color compassColor = Color(0xFFFF9800);
  static const Color rulerColor = Color(0xFFFF7A00);
  static const Color converterColor = Color(0xFFFF8F00);
  static const Color qrColor = Color(0xFFFFA726);
  static const Color imageToolsColor = Color(0xFFFF6D00);
  static const Color levelColor = Color(0xFFE57C00);

  // Semantic
  static const Color success = Color(0xFF2E7D32);
  static const Color error = Color(0xFFD32F2F);
  static const Color warning = Color(0xFFFF8F00);
  static const Color info = Color(0xFFFFA000);

  // Gradients
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [Color(0xFFFFC107), Color(0xFFFF7A00)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient secondaryGradient = LinearGradient(
    colors: [Color(0xFF2B1E12), Color(0xFF141414)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
}
