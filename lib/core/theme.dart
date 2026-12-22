import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// "BotStudio" identity: alive premium SaaS for business owners.
/// Deep emerald + warm amber on soft ivory, glass depth.
/// Type: Plus Jakarta Sans (rounded, friendly app headings) + Inter
/// body — modern app typography, never serif/resume-like.
abstract final class AppColors {
  static const emerald = Color(0xFF0B5D4E);
  static const emeraldDeep = Color(0xFF073F35);
  static const emeraldSoft = Color(0xFFE3EFE9);
  static const amber = Color(0xFFC98A1B);
  static const amberLight = Color(0xFFF0C56B);
  static const ivory = Color(0xFFF7F3EA);
  static const ink = Color(0xFF14201C);
  static const rust = Color(0xFFB4502E);
  static const slate = Color(0xFF4A5A55);

  /// Owner-chosen bot colour (the form). Defaults to deep emerald;
  /// the studio chrome stays emerald/amber/ivory around it.
  static Color primary = emerald;

  // Semantic aliases used across screens.
  static const bg = ivory;
  static const bgDeep = Color(0xFFEFE8DA);
  static const card = Color(0xFFFFFDF8);
  static const cardSoft = Color(0xFFF3EEE2);
  static const stroke = Color(0xFFE2DAC8);
  static const text = ink;
  static const muted = Color(0xFF5C6B64);
  static const faint = Color(0xFF93A29A);
  static const mint = Color(0xFF178A63);
  static const rose = rust;
  static const cyan = Color(0xFF0E6E63);
  static const violetSoft = amber;
  static Color get violet => primary;
  static const brass = amber;
  static const brassLight = amberLight;
  static const bakelite = ink;
  static const signalRed = rust;
  static const lamp = amberLight;
  static const enamel = emeraldDeep;

  /// Emerald glass hero (dashboard "Your AI is live", inspector).
  static const LinearGradient heroGradient = LinearGradient(
    colors: [Color(0xFF0E6B58), emerald, emeraldDeep],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Owner colour, deepened toward emerald — buttons, bot bubbles.
  static LinearGradient get accentGradient => LinearGradient(
        colors: [
          Color.lerp(primary, Colors.white, 0.10)!,
          primary,
          Color.lerp(primary, emeraldDeep, 0.35)!,
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      );

  static const softShadow = [
    BoxShadow(
      color: Color(0x14073F35),
      blurRadius: 24,
      offset: Offset(0, 10),
    ),
  ];

  /// Modern app display: Plus Jakarta Sans ExtraBold, tight tracking.
  /// Greetings, hero headlines, big numbers.
  static TextStyle display({double size = 30, Color color = ink}) =>
      GoogleFonts.plusJakartaSans(
        fontSize: size,
        fontWeight: FontWeight.w800,
        height: 1.14,
        letterSpacing: -0.6,
        color: color,
      );

  /// Section / card headings in the same friendly app font.
  static TextStyle heading(
          {double size = 16.5,
          Color color = ink,
          FontWeight weight = FontWeight.w700}) =>
      GoogleFonts.plusJakartaSans(
        fontSize: size,
        fontWeight: weight,
        height: 1.25,
        letterSpacing: -0.3,
        color: color,
      );

  static TextStyle plateLabel({double size = 13, Color color = ink}) =>
      GoogleFonts.plusJakartaSans(
        fontSize: size,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
        color: color,
      );
}

ThemeData buildTheme() {
  final base = ThemeData.light(useMaterial3: true);
  final body = GoogleFonts.interTextTheme(base.textTheme);
  // Headings/display in Plus Jakarta Sans, body in Inter.
  TextStyle jakarta(TextStyle? s, FontWeight w) => GoogleFonts.plusJakartaSans(
      textStyle: s, fontWeight: w, letterSpacing: -0.4);
  final textTheme = body.copyWith(
    displayLarge: jakarta(body.displayLarge, FontWeight.w800),
    displayMedium: jakarta(body.displayMedium, FontWeight.w800),
    displaySmall: jakarta(body.displaySmall, FontWeight.w800),
    headlineLarge: jakarta(body.headlineLarge, FontWeight.w800),
    headlineMedium: jakarta(body.headlineMedium, FontWeight.w700),
    headlineSmall: jakarta(body.headlineSmall, FontWeight.w700),
    titleLarge: jakarta(body.titleLarge, FontWeight.w700),
    titleMedium: jakarta(body.titleMedium, FontWeight.w700),
    titleSmall: jakarta(body.titleSmall, FontWeight.w700),
    labelLarge: jakarta(body.labelLarge, FontWeight.w700),
  );
  return base.copyWith(
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: base.colorScheme.copyWith(
      primary: AppColors.emerald,
      secondary: AppColors.amber,
      surface: AppColors.card,
      onSurface: AppColors.text,
    ),
    textTheme: textTheme.apply(
        bodyColor: AppColors.text, displayColor: AppColors.text),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700, fontSize: 14.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700, fontSize: 14.5),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        textStyle: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w700, fontSize: 14),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: AppColors.card,
      hintStyle: const TextStyle(color: AppColors.faint, fontSize: 15),
      labelStyle: const TextStyle(color: AppColors.muted),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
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
        borderSide: const BorderSide(color: AppColors.emerald, width: 1.8),
      ),
    ),
    dialogTheme: const DialogThemeData(
      backgroundColor: AppColors.card,
      surfaceTintColor: Colors.transparent,
    ),
    chipTheme: base.chipTheme.copyWith(
      backgroundColor: AppColors.card,
      side: const BorderSide(color: AppColors.stroke),
      labelStyle: GoogleFonts.plusJakartaSans(
          color: AppColors.text, fontSize: 13, fontWeight: FontWeight.w600),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? Colors.white : null,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (s) => s.contains(WidgetState.selected) ? AppColors.emerald : null,
      ),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: AppColors.emeraldDeep,
      contentTextStyle: const TextStyle(color: Colors.white),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
  );
}
