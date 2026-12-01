import 'package:flutter/material.dart';

/// RewindPay premium fintech security colour palette.
///
/// - Deep purple   #5B21B6
/// - Primary violet #7C3AED
/// - Accent lavender #C4B5FD
/// - Background    #FAF7FF
/// - White         #FFFFFF
/// - Text          #1F1635
/// - Secondary text #7C748D
class AppColors {
  const AppColors._();

  static const Color deepPurple = Color(0xFF5B21B6);
  static const Color primaryViolet = Color(0xFF7C3AED);
  static const Color accentLavender = Color(0xFFC4B5FD);
  static const Color softLavender = Color(0xFFF3EEFF);
  static const Color cardBorder = Color(0xFFEAE2FA);
  static const Color background = Color(0xFFFAF7FF);
  static const Color white = Color(0xFFFFFFFF);
  static const Color text = Color(0xFF1F1635);
  static const Color secondaryText = Color(0xFF7C748D);

  // Semantic protection & risk status colors.
  static const Color safeGreen = Color(0xFF059669);
  static const Color safeGreenBg = Color(0xFFECFDF5);
  static const Color warningAmber = Color(0xFFD97706);
  static const Color warningAmberBg = Color(0xFFFFFBEB);
  static const Color dangerRed = Color(0xFFDC2626);
  static const Color dangerRedBg = Color(0xFFFEF2F2);

  /// Subtle purple gradient used on the primary button and logo.
  static const LinearGradient purpleGradient = LinearGradient(
    colors: [deepPurple, primaryViolet],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Deep purple header gradient used on the dashboard header and hero card.
  static const LinearGradient headerGradient = LinearGradient(
    colors: [Color(0xFF4C1D95), deepPurple, primaryViolet],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Soft background gradient for screen depth.
  static const LinearGradient backgroundGradient = LinearGradient(
    colors: [background, Color(0xFFF5EEFF)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );
}

class AppTheme {
  const AppTheme._();

  static ThemeData light() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: AppColors.background,
      colorScheme: const ColorScheme.light(
        primary: AppColors.primaryViolet,
        secondary: AppColors.deepPurple,
        surface: AppColors.white,
        onPrimary: AppColors.white,
        onSurface: AppColors.text,
      ),
      fontFamily: 'Inter',
      textTheme: const TextTheme(
        displayLarge: TextStyle(
          color: AppColors.text,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
        ),
        headlineMedium: TextStyle(
          color: AppColors.text,
          fontWeight: FontWeight.w700,
          letterSpacing: -0.25,
        ),
        titleLarge: TextStyle(
          color: AppColors.text,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: TextStyle(
          color: AppColors.text,
          fontWeight: FontWeight.w400,
          height: 1.5,
        ),
        bodyMedium: TextStyle(
          color: AppColors.secondaryText,
          fontWeight: FontWeight.w400,
          height: 1.5,
        ),
        labelLarge: TextStyle(
          color: AppColors.white,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          foregroundColor: AppColors.white,
          elevation: 0,
          padding: EdgeInsets.zero,
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: AppColors.white,
      ),
    );
  }
}
