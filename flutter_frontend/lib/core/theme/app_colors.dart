import 'package:flutter/material.dart';

/// "Warm Ember" color palette — golden hour studio vibes
class AppColors {
  AppColors._();

  // ── Surface Colors ──
  static const Color background = Color(0xFF1A1410);
  static const Color card = Color(0xFF2A2118);
  static const Color elevated = Color(0xFF3D3028);
  static const Color surfaceLight = Color(0xFF4D3F33);

  // ── Accent Colors ──
  static const Color accent = Color(0xFFE8944A);
  static const Color accentSecondary = Color(0xFFC75B3A);
  static const Color accentTertiary = Color(0xFFE2C87E);

  // ── Text Colors ──
  static const Color textPrimary = Color(0xFFF5EDE4);
  static const Color textSecondary = Color(0xFFA89585);
  static const Color textDisabled = Color(0xFF6B5C50);

  // ── Stem Colors ──
  static const Color stemVocals = Color(0xFFE87D6A);
  static const Color stemDrums = Color(0xFF6AC1E8);
  static const Color stemBass = Color(0xFFE8C84A);
  static const Color stemGuitar = Color(0xFF7AE87D);
  static const Color stemPiano = Color(0xFFC87AE8);
  static const Color stemOther = Color(0xFFE8A87A);

  // ── Status Colors ──
  static const Color success = Color(0xFF7AE89D);
  static const Color error = Color(0xFFE85D5D);
  static const Color warning = Color(0xFFE8C44A);

  // ── Gradients ──
  static const LinearGradient backgroundGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [Color(0xFF1A1410), Color(0xFF120E0A)],
  );

  static const LinearGradient accentGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFFE8944A), Color(0xFFC75B3A)],
  );

  static const RadialGradient warmGlow = RadialGradient(
    colors: [Color(0x30E8944A), Colors.transparent],
  );

  /// Get color for a stem name
  static Color stemColor(String stemName) {
    switch (stemName.toLowerCase()) {
      case 'vocals':
        return stemVocals;
      case 'drums':
        return stemDrums;
      case 'bass':
        return stemBass;
      case 'guitar':
        return stemGuitar;
      case 'piano':
        return stemPiano;
      default:
        return stemOther;
    }
  }
}
