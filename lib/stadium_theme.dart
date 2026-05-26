import 'package:flutter/material.dart';

class StadiumTheme {
  // Brand Colors (Sports / Stadium theme)
  static const Color primaryGreen = Color(0xFF10B981); // Turf Emerald Green
  static const Color primaryGreenDark = Color(0xFF059669); 
  static const Color accentOrange = Color(0xFFF97316); // High-vis Neon Orange
  static const Color accentOrangeDark = Color(0xFFEA580C);

  // Exclusive Light Mode Colors
  static const Color lightBg = Color(0xFFF8FAFC); // Athletic Court Grey
  static const Color lightCard = Color(0xFFFFFFFF); // Pure White Card
  static const Color lightTextPrimary = Color(0xFF0F172A);
  static const Color lightTextSecondary = Color(0xFF64748B);
  static const Color lightBorder = Color(0xFFE2E8F0);

  // Premium Gradients
  static const LinearGradient sportGradient = LinearGradient(
    colors: [primaryGreen, Color(0xFF06B6D4)], // Green to Electric Teal
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient orangeGradient = LinearGradient(
    colors: [accentOrange, Color(0xFFEF4444)], // Orange to Athletic Red
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // Premium subtle shadow for cards
  static List<BoxShadow> softShadow(BuildContext context) {
    return [
      BoxShadow(
        color: Colors.grey.withOpacity(0.08),
        blurRadius: 16,
        offset: const Offset(0, 8),
      ),
    ];
  }

  // Elegant border radius tokens
  static BorderRadius cardRadius = BorderRadius.circular(18.0);
  static BorderRadius buttonRadius = BorderRadius.circular(14.0);

  // Modern typographic scale with an athletic feel (Light mode only)
  static TextStyle headline(BuildContext context, {Color? color}) {
    return TextStyle(
      fontSize: 24,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.5,
      color: color ?? lightTextPrimary,
    );
  }

  static TextStyle subheadline(BuildContext context, {Color? color}) {
    return TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.bold,
      color: color ?? lightTextSecondary,
    );
  }

  static TextStyle bodyBold(BuildContext context, {Color? color}) {
    return TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w700,
      color: color ?? lightTextPrimary,
    );
  }

  static TextStyle bodyMedium(BuildContext context, {Color? color}) {
    return TextStyle(
      fontSize: 14,
      fontWeight: FontWeight.w500,
      color: color ?? lightTextSecondary,
    );
  }

  static TextStyle caption(BuildContext context, {Color? color}) {
    return TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w500,
      letterSpacing: 0.2,
      color: color ?? lightTextSecondary,
    );
  }

  // Full Material 3 Light Theme
  static ThemeData getLightTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: lightBg,
      primaryColor: primaryGreenDark,
      colorScheme: const ColorScheme.light(
        primary: primaryGreenDark,
        secondary: accentOrangeDark,
        background: lightBg,
        surface: lightCard,
        onPrimary: Colors.white,
        onSecondary: Colors.white,
        onBackground: lightTextPrimary,
        onSurface: lightTextPrimary,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: TextStyle(
          color: lightTextPrimary,
          fontSize: 20,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.5,
        ),
        iconTheme: IconThemeData(color: lightTextPrimary),
      ),
      cardTheme: CardThemeData(
        color: lightCard,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: cardRadius,
          side: const BorderSide(color: lightBorder, width: 1),
        ),
      ),
    );
  }
}
