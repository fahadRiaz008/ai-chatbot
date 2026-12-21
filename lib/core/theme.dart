import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// "Mera Counter" identity: bright, friendly, chunky 3D-clay feel.
abstract final class AppColors {
  static const sky = Color(0xFFDDF1FF);
  static const skyDeep = Color(0xFF0284C7);
  static const mango = Color(0xFFF59E0B);
  static const leaf = Color(0xFF178A55);
  static const tomato = Color(0xFFE5483B);
  static const ink = Color(0xFF17263A);
  static Color primary = mango;
  static const brass = mango;
  static const brassLight = Color(0xFFFFD98A);
  static const bakelite = ink;
  static const ivory = Colors.white;
  static const signalRed = tomato;
  static const lamp = mango;
  static const enamel = skyDeep;
  static const bg = Color(0xFFF2F9FF);
  static const bgDeep = Color(0xFFEAF5FF);
  static const card = Colors.white;
  static const cardSoft = Color(0xFFF6FBFF);
  static const stroke = Color(0xFFDCEBF7);
  static Color get violet => primary;
  static const violetSoft = Color(0xFFFFC53D);
  static const indigo = skyDeep;
  static const cyan = skyDeep;
  static const mint = leaf;
  static const amber = mango;
  static const rose = tomato;
  static const text = ink;
  static const muted = Color(0xFF5B6B7F);
  static const faint = Color(0xFF8CA0B5);
  static LinearGradient get heroGradient => const LinearGradient(
      colors: [sky, Color(0xFFF2F9FF)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight);
  static LinearGradient get accentGradient => LinearGradient(
      colors: [primary, Color.lerp(primary, tomato, 0.35)!],
      begin: Alignment.centerLeft,
      end: Alignment.centerRight);
  static TextStyle plateLabel({double size = 13, Color color = ink}) =>
      GoogleFonts.nunito(
          fontSize: size,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
          color: color);
}

ThemeData buildTheme() {
  final base = ThemeData.light(useMaterial3: true);
  final body = GoogleFonts.nunitoTextTheme(base.textTheme);
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: base.colorScheme.copyWith(
        primary: AppColors.primary,
        secondary: AppColors.leaf,
        surface: AppColors.card,
        onSurface: AppColors.text),
    textTheme:
        body.apply(bodyColor: AppColors.text, displayColor: AppColors.text),
    inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        hintStyle: const TextStyle(color: AppColors.faint, fontSize: 15),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: AppColors.stroke)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: const BorderSide(color: AppColors.stroke)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: AppColors.primary, width: 2))),
    dialogTheme: const DialogThemeData(
        backgroundColor: Colors.white, surfaceTintColor: Colors.transparent),
    chipTheme: base.chipTheme.copyWith(
        backgroundColor: Colors.white,
        side: const BorderSide(color: AppColors.stroke),
        labelStyle: const TextStyle(color: AppColors.text, fontSize: 13)),
    snackBarTheme: SnackBarThemeData(
        backgroundColor: AppColors.ink,
        contentTextStyle: const TextStyle(color: Colors.white),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
  );
}
