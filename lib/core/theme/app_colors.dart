import 'package:flutter/material.dart';

abstract final class AppColors {
  static const cream = Color(0xFFFAF0DC);
  static const creamLight = Color(0xFFFFF9EE);
  static const creamDark = Color(0xFFF1E4C9);
  static const forest = Color(0xFF204020);
  static const forestLight = Color(0xFF2F5A2F);
  static const forestMuted = Color(0xFF4B6B4B);
  static const purple = Color(0xFF402050);
  static const purpleAccent = Color(0xFF9060E0);
  static const gold = Color(0xFFF0C050);
  static const goldDeep = Color(0xFFB98A1E);
  static const sky = Color(0xFF90C0F0);
  static const skyDeep = Color(0xFF4080D0);
  static const ink = Color(0xFF211D15);
  static const muted = Color(0xFF6D6455);
  static const outline = Color(0xFFD8C9AC);
  static const success = Color(0xFF2E7D32);
  static const danger = Color(0xFFB3261E);
  static const white = Color(0xFFFFFFFF);

  static const heroGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [forest, purple],
  );

  static const sunriseGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [gold, Color(0xFFF3D98C)],
  );

  static Color forCategory(String category) {
    switch (category) {
      case 'viewpoint':
        return skyDeep;
      case 'temple':
        return goldDeep;
      case 'eatery':
        return purpleAccent;
      case 'trail':
        return forestLight;
      default:
        return muted;
    }
  }
}
