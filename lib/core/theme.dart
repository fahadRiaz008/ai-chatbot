import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Switchboard identity: a vintage telephone exchange.
/// Enamel green board, brushed-brass jacks, bakelite black, ivory
/// labels, signal-red cables and amber lamps. Deliberately NOT a
/// generic AI theme: no purple gradients, no orb, no robot.
abstract final class AppColors {
  static const enamel = Color(0xFF2F4A45);
  static const enamelDeep = Color(0xFF223832);
  static const brass = Color(0xFFB8913F);
  static const brassLight = Color(0xFFF2D38A);
  static const bakelite = Color(0xFF1E2326);
  static const ivory = Color(0xFFE9E6DA);
  static const signalRed = Color(0xFFC8372D);
  static const lamp = Color(0xFFF2B134);

  // Semantic slots used across the app, mapped onto the board.
  static const bg = Color(0xFF243B36);
  static const bgDeep = bakelite;
  static const card = Color(0xFF2F4A45);
  static const cardSoft = Color(0xFF3A5A52);
  static const stroke = Color(0xFF4A6B60);
  static const violet = brass;
  static const violetSoft = brassLight;
  static const indigo = enamel;
  static const cyan = lamp;
  static const mint = Color(0xFF7FB069);
  static const amber = lamp;
  static const rose = signalRed;
  static const text = ivory;
  static const muted = Color(0xFFC9C4B2);
  static const faint = Color(0xFF9AA79B);

  static const heroGradient = LinearGradient(
    colors: [enamelDeep, enamel, Color(0xFF3E6055)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );
  static const accentGradient = LinearGradient(
    colors: [Color(0xFF8A6A2B), brass, brassLight],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  /// Condensed engraved-plate labels (Barlow Condensed).
  static TextStyle plateLabel({double size = 13, Color color = ivory}) =>
      GoogleFonts.barlowCondensed(
        fontSize: size,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.6,
        color: color,
      );
}

ThemeData buildTheme() {
  final base = ThemeData.dark(useMaterial3: true);
  final body = GoogleFonts.sourceSans3TextTheme(base.textTheme);
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: base.colorScheme.copyWith(
      primary: AppColors.brass,
      secondary: AppColors.lamp,
      surface: AppColors.card,
      onSurface: AppColors.text,
    ),
    textTheme: body.apply(
      bodyColor: AppColors.text,
      displayColor: AppColors.text,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.bgDeep,
      hintStyle: const TextStyle(color: AppColors.faint, fontSize: 14),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.stroke),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.stroke),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(color: AppColors.brass, width: 1.6),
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
