import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

class AppTheme {
  static final _shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(16));

  /// Consumer: soft, friendly, cream background.
  static ThemeData consumer() {
    final base = ColorScheme.fromSeed(
      seedColor: AppColors.primary,
      primary: AppColors.primary,
      secondary: AppColors.grass,
      surface: AppColors.milk,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: base,
      scaffoldBackgroundColor: AppColors.cream,
      appBarTheme: AppBarTheme(
        backgroundColor: AppColors.cream,
        elevation: 0,
        centerTitle: false,
        foregroundColor: AppColors.ink,
        titleTextStyle: GoogleFonts.nunito(
            fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.ink),
      ),
      cardTheme: CardThemeData(
        color: AppColors.milk,
        elevation: 0,
        shape: _shape,
        margin: const EdgeInsets.symmetric(vertical: 6),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(54),
          shape: const StadiumBorder(),
          textStyle: GoogleFonts.nunito(fontSize: 17, fontWeight: FontWeight.w800),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: AppColors.milk,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: AppColors.milk,
        indicatorColor: AppColors.primary.withOpacity(.12),
      ),
    );
  }

  /// Rider: dark, high contrast, giant touch targets for one-handed use at 5 AM.
  static ThemeData rider() {
    final base = ColorScheme.fromSeed(
      seedColor: AppColors.grass,
      brightness: Brightness.dark,
      primary: AppColors.grass,
      surface: AppColors.nightCard,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: base,
      scaffoldBackgroundColor: AppColors.night,
      cardTheme: CardThemeData(
        color: AppColors.nightCard,
        elevation: 0,
        shape: _shape,
        margin: const EdgeInsets.symmetric(vertical: 6),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.grass,
          foregroundColor: Colors.black,
          minimumSize: const Size.fromHeight(68),
          shape: _shape,
          textStyle: GoogleFonts.nunito(fontSize: 20, fontWeight: FontWeight.w900),
        ),
      ),
    );
  }

  /// Admin: clean light dashboard.
  static ThemeData admin() {
    return consumer().copyWith(
      scaffoldBackgroundColor: const Color(0xFFF5F7FA),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          minimumSize: const Size(120, 46),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      ),
    );
  }
}