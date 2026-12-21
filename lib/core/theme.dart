import 'package:flutter/material.dart';

/// Deep violet / indigo + cyan glow — this system's own identity,
/// deliberately distinct from Inventory's emerald Aurora Glass and
/// Phintech's teal.
abstract final class AppColors {
  static const bg = Color(0xFF0A0E21);
  static const bgDeep = Color(0xFF070A18);
  static const card = Color(0xFF141A36);
  static const cardSoft = Color(0xFF1A2145);
  static const stroke = Color(0xFF262F5C);
  static const violet = Color(0xFF7C3AED);
  static const violetSoft = Color(0xFFA78BFA);
  static const indigo = Color(0xFF4F46E5);
  static const cyan = Color(0xFF22D3EE);
  static const mint = Color(0xFF34D399);
  static const amber = Color(0xFFFBBF24);
  static const rose = Color(0xFFFB7185);
  static const text = Color(0xFFF1F5FF);
  static const muted = Color(0xFF9AA6CF);
  static const faint = Color(0xFF64719C);

  static const heroGradient = LinearGradient(
    colors: [Color(0xFF4C1D95), Color(0xFF4F46E5), Color(0xFF0E7490)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const accentGradient = LinearGradient(
    colors: [violet, cyan],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );
}

ThemeData buildTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: base.colorScheme.copyWith(
      primary: AppColors.violet,
      secondary: AppColors.cyan,
      surface: AppColors.card,
      onSurface: AppColors.text,
    ),
    textTheme: base.textTheme.apply(
      bodyColor: AppColors.text,
      displayColor: AppColors.text,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.bgDeep,
      hintStyle: const TextStyle(color: AppColors.faint, fontSize: 14),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.stroke),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.stroke),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.cyan, width: 1.4),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: AppColors.cardSoft,
      side: const BorderSide(color: AppColors.stroke),
      labelStyle: const TextStyle(color: AppColors.text, fontSize: 12.5),
    ),
  );
}
