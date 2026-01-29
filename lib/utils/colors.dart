import 'package:flutter/material.dart';

class AppColors {
  // Primary Colors
  static const Color primary = Color.fromARGB(255, 76, 140, 175); // Green
  static const Color primaryVariant = Color.fromARGB(255, 8, 71, 127);
  static const Color secondary = Color(0xFF757575);
  static const Color secondaryVariant = Color(0xFF49454F);
  
  // Background Colors
  static const Color background = Color(0xFFF5F5F5);
  static const Color surface = Color(0xFFFFFFFF);
  
  // Text Colors
  static const Color onPrimary = Color(0xFFFFFFFF);
  static const Color onSecondary = Color(0xFFFFFFFF);
  static const Color onBackground = Color(0xFF1C1B1F);
  static const Color onSurface = Color(0xFF1C1B1F);
  
  // State Colors
  static const Color error = Color(0xFFB3261E);
  static const Color success = Color(0xFF2E7D32);
  static const Color warning = Color(0xFFF57C00);
  static const Color info = Color(0xFF0288D1);
  
  // Additional Colors
  static const Color disabled = Color(0xFF9E9E9E);
  static const Color hint = Color(0xFF757575);
  static const Color border = Color(0xFFE0E0E0);
  static const Color shadow = Color(0x33000000);
  static const Color divider = Color(0xFFE0E0E0);
  
  // Status Colors
  static const Color pending = Color(0xFFFF9800);
  static const Color confirmed = Color(0xFF2196F3);
  static const Color completed = Color(0xFF4CAF50);
  static const Color cancelled = Color(0xFFF44336);
  static const Color inProgress = Color(0xFF9C27B0);
  
  // Transparent
  static const Color transparent = Colors.transparent;
}